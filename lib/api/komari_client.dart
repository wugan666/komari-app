import 'dart:isolate';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:web_socket_channel/io.dart';

import '../models/instance.dart';
import '../models/metrics.dart';
import '../models/node.dart';
import '../util/json.dart';
import 'komari_exception.dart';

/// 访问 Komari 主控：JSON-RPC（POST /api/rpc2）、普通 HTTP 与 WebSocket 都由它加上认证头。
///
/// - 账号密码：Cookie: session_token=…
/// - API Key：Authorization: Bearer …
/// - 游客：不带认证
/// 所有请求都带 Origin（主控会校验 WebSocket 与跨域请求的来源）。
class KomariClient {
  KomariClient({required this.instance, this.credential, Dio? dio})
    : baseUri = normalizeBaseUrl(instance.baseUrl) ?? Uri.parse('https://invalid.invalid'),
      dio = dio ?? _sharedDio;

  final Instance instance;
  final String? credential;
  final Uri baseUri;
  final Dio dio;

  static String userAgent = 'Komari-App/2.0';

  static final Dio _sharedDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 60),
      sendTimeout: const Duration(seconds: 120),
      validateStatus: (_) => true,
      followRedirects: false,
    ),
  );

  bool get isAdmin => instance.isAdmin;

  /// 主控对敏感操作（文件修改、开始上传等）要求 2FA 二次验证时调用：
  /// 请用户输入验证码并调用 [verifyStepUp]，成功返回 true，原请求随后重试一次。
  /// 由界面层注册（lib/widgets/step_up.dart）；未注册时直接抛出原错误。
  static Future<bool> Function(KomariClient client)? stepUpHandler;

  /// admin:exec 的页面自带验证码输入，不走通用二次验证
  static const _ownTwoFactorFlow = {'admin:exec'};

  Future<bool> _stepUp(KomariException error) async {
    if (!error.isStepUpRequired || instance.authMode != AuthMode.password) return false;
    final handler = stepUpHandler;
    return handler != null && await handler(this);
  }

  /// POST /api/admin/2fa/verify：验证成功后约 5 分钟内的敏感操作不再要求验证码。
  Future<void> verifyStepUp(String code) async {
    await _sendOnce<String>(
      'POST',
      '/api/admin/2fa/verify',
      data: jsonEncode({'code': code}),
      headers: {'Content-Type': 'application/json'},
      responseType: ResponseType.plain,
      timeout: const Duration(seconds: 20),
    );
  }

  /// 补全协议（默认 https），去掉末尾斜杠。
  static Uri? normalizeBaseUrl(String raw) {
    var text = raw.trim();
    while (text.endsWith('/')) {
      text = text.substring(0, text.length - 1);
    }
    if (text.isEmpty) return null;
    final lower = text.toLowerCase();
    // "https://" 去掉斜杠后只剩 "https:"，不能再补成 https://https:
    if (!lower.startsWith('http:') && !lower.startsWith('https:')) text = 'https://$text';
    final uri = Uri.tryParse(text);
    if (uri == null || uri.host.isEmpty) return null;
    return uri;
  }

  String get origin {
    final host = baseUri.host.contains(':') ? '[${baseUri.host}]' : baseUri.host;
    return baseUri.hasPort ? '${baseUri.scheme}://$host:${baseUri.port}' : '${baseUri.scheme}://$host';
  }

  /// 认证与来源请求头；HTTP、WebSocket 都用它。
  Map<String, String> get authHeaders {
    final headers = <String, String>{'Origin': origin, 'User-Agent': userAgent};
    final token = credential;
    if (token != null && token.isNotEmpty) {
      switch (instance.authMode) {
        case AuthMode.apiKey:
          headers['Authorization'] = 'Bearer $token';
        case AuthMode.password:
          headers['Cookie'] = 'session_token=$token';
        case AuthMode.guest:
          break;
      }
    }
    return headers;
  }

  Uri url(String path, [Map<String, String>? query]) {
    var basePath = baseUri.path;
    while (basePath.endsWith('/')) {
      basePath = basePath.substring(0, basePath.length - 1);
    }
    return baseUri.replace(
      path: basePath + (path.startsWith('/') ? path : '/$path'),
      queryParameters: (query == null || query.isEmpty) ? null : query,
    );
  }

  Uri webSocketUrl(String path, [Map<String, String>? query]) =>
      url(path, query).replace(scheme: baseUri.scheme == 'http' ? 'ws' : 'wss');

  /// 带认证头连接 WebSocket（终端等）。握手失败会在 channel.ready 上报错。
  IOWebSocketChannel connectWebSocket(String path, {Map<String, String>? query, Duration? pingInterval}) =>
      IOWebSocketChannel.connect(
        webSocketUrl(path, query),
        headers: authHeaders,
        pingInterval: pingInterval,
        connectTimeout: const Duration(seconds: 15),
      );

  /// 发送普通 HTTP 请求（上传、下载等）；非 2xx 抛 KomariException。
  /// 主控要求 2FA 二次验证时，验证后重试一次（流式请求体无法重发，不重试）。
  Future<Response<T>> send<T>(
    String method,
    String path, {
    Map<String, String>? query,
    Object? data,
    Map<String, String>? headers,
    ResponseType responseType = ResponseType.json,
    Duration? timeout,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
    CancelToken? cancelToken,
  }) async {
    Future<Response<T>> once() => _sendOnce<T>(
      method,
      path,
      query: query,
      data: data,
      headers: headers,
      responseType: responseType,
      timeout: timeout,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
      cancelToken: cancelToken,
    );
    try {
      return await once();
    } on KomariException catch (e) {
      if (data is Stream || !await _stepUp(e)) rethrow;
      return once();
    }
  }

  Future<Response<T>> _sendOnce<T>(
    String method,
    String path, {
    Map<String, String>? query,
    Object? data,
    Map<String, String>? headers,
    ResponseType responseType = ResponseType.json,
    Duration? timeout,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
    CancelToken? cancelToken,
  }) async {
    final Response<T> response;
    try {
      response = await dio.requestUri<T>(
        url(path, query),
        data: data,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
        options: Options(
          method: method,
          headers: {...authHeaders, ...?headers},
          responseType: responseType,
          receiveTimeout: timeout,
          sendTimeout: timeout,
        ),
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      throw KomariException(KomariErrorKind.network, e.message ?? e.error?.toString() ?? e.type.name);
    }
    final status = response.statusCode ?? 0;
    if (status >= 200 && status < 300) return response;
    final message = errorMessage(response.data);
    // 主控对敏感操作缺少 2FA 二次验证时也回 401，但会话仍然有效
    if (KomariException.isStepUpMessage(message)) throw KomariException.twoFactor(message);
    if (status == 401) throw KomariException.unauthorized(message);
    throw KomariException(KomariErrorKind.http, message.isEmpty ? 'HTTP $status' : message, code: status);
  }

  /// 从错误响应体里取出可读的信息
  static String errorMessage(Object? data) {
    Object? body = data;
    if (body is List<int>) body = utf8.decode(body, allowMalformed: true);
    if (body is String) {
      final text = body;
      try {
        body = jsonDecode(text);
      } catch (_) {
        return text.length > 300 ? text.substring(0, 300) : text.trim();
      }
    }
    final map = asMap(body);
    final message = map['message'];
    if (message is String && message.isNotEmpty) return message;
    final error = map['error'];
    if (error is Map && error['message'] is String) return error['message'] as String;
    if (error is String) return error;
    return '';
  }

  int _requestId = 0;

  /// 调用 JSON-RPC 方法，返回 result（任意 JSON）。
  /// 主控要求 2FA 二次验证时，验证后重试一次。
  Future<dynamic> call(
    String method, [
    Map<String, dynamic>? params,
    Duration timeout = const Duration(seconds: 30),
  ]) async {
    try {
      return await _callOnce(method, params, timeout);
    } on KomariException catch (e) {
      if (_ownTwoFactorFlow.contains(method) || !await _stepUp(e)) rethrow;
      return _callOnce(method, params, timeout);
    }
  }

  Future<dynamic> _callOnce(String method, Map<String, dynamic>? params, Duration timeout) async {
    final body = <String, dynamic>{'jsonrpc': '2.0', 'id': ++_requestId, 'method': method};
    if (params != null) body['params'] = params;
    final response = await _sendOnce<String>(
      'POST',
      '/api/rpc2',
      data: jsonEncode(body),
      headers: {'Content-Type': 'application/json'},
      responseType: ResponseType.plain,
      timeout: timeout,
    );
    final text = response.data ?? '';
    // History and file listings can run to megabytes; parse those on another
    // isolate so the UI keeps its frames.
    if (text.length > _isolateDecodeThreshold) return Isolate.run(() => decodeRpc(text));
    return decodeRpc(text);
  }

  static const _isolateDecodeThreshold = 64 * 1024;

  static dynamic decodeRpc(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } catch (e) {
      throw KomariException(KomariErrorKind.decoding, e.toString());
    }
    final map = asMap(json);
    final error = map['error'];
    if (error != null) {
      final e = asMap(error);
      throw KomariException(KomariErrorKind.rpc, asString(e['message']) ?? 'RPC error', code: asInt(e['code']));
    }
    return map['result'];
  }

  // MARK: 常用方法

  Future<List<Node>> nodes() async {
    final map = asMap(await call('common:getNodes'));
    final list = map.values.map((v) => Node(asMap(v))).toList();
    list.sort((a, b) {
      final w = a.weight.compareTo(b.weight);
      return w != 0 ? w : a.displayName.compareTo(b.displayName);
    });
    return list;
  }

  Future<Map<String, NodeStatus>> latestStatus() async {
    final map = asMap(await call('common:getNodesLatestStatus'));
    return map.map((key, value) => MapEntry(key, NodeStatus(asMap(value))));
  }

  /// 查询历史指标（如 cpu.usage、memory.used、net.in.rate、load.average、ping.latency_ms）
  Future<List<MetricSeries>> queryMetrics({
    required String uuid,
    required List<String> keys,
    required int hours,
    int maxPoints = 300,
    String aggregation = 'avg',
  }) async {
    final result = asMap(
      await call('public:queryMetrics', {
        'metric_keys': keys,
        'entity_id': uuid,
        'hours': hours,
        'max_points': maxPoints,
        'aggregation': aggregation,
        'fill_empty': true,
      }),
    );
    return asList(result['series']).map((s) => MetricSeries.fromJson(asMap(s))).toList();
  }

  Future<List<PingMetricStat>> pingStats({required String uuid, required int hours, int maxPoints = 300}) async {
    final result = asMap(
      await call('public:getPingMetricStats', {'entity_id': uuid, 'hours': hours, 'max_points': maxPoints}),
    );
    return asList(result['stats']).map((s) => PingMetricStat(asMap(s))).toList();
  }

  // MARK: 登录

  /// 账号密码登录（POST /api/login），返回 session_token。需要两步验证码时抛 twoFactorRequired。
  static Future<String> login({
    required Uri baseUri,
    required String username,
    required String password,
    String? otp,
  }) async {
    final probe = KomariClient(
      instance: Instance(id: '', name: '', baseUrl: baseUri.toString(), authMode: AuthMode.password),
    );
    final body = <String, dynamic>{'username': username, 'password': password};
    if (otp != null && otp.isNotEmpty) body['2fa_code'] = otp;
    final Response<String> response;
    try {
      response = await probe.dio.requestUri<String>(
        probe.url('/api/login'),
        data: jsonEncode(body),
        options: Options(
          method: 'POST',
          headers: {...probe.authHeaders, 'Content-Type': 'application/json'},
          responseType: ResponseType.plain,
        ),
      );
    } on DioException catch (e) {
      throw KomariException(KomariErrorKind.network, e.message ?? e.type.name);
    }
    Map<String, dynamic> json = const {};
    try {
      json = asMap(jsonDecode(response.data ?? ''));
    } catch (_) {}
    if (json['requires_2fa'] == true) throw KomariException.twoFactor(asString(json['message']) ?? '');
    final status = response.statusCode ?? 0;
    if (status < 200 || status >= 300) {
      final message = errorMessage(response.data);
      throw KomariException(KomariErrorKind.http, message.isEmpty ? 'HTTP $status' : message, code: status);
    }
    final token = sessionToken(response.headers[HttpHeaders.setCookieHeader] ?? const []);
    if (token == null) throw const KomariException(KomariErrorKind.http, 'No session cookie');
    return token;
  }

  static String? sessionToken(List<String> setCookies) {
    for (final header in setCookies) {
      final match = RegExp(r'session_token=([^;,\s]+)').firstMatch(header);
      if (match != null) return match.group(1);
    }
    return null;
  }

  Future<void> logout() async {
    if (instance.authMode != AuthMode.password) return;
    try {
      // Komari serves logout on GET only (original and fork alike).
      await send<dynamic>('GET', '/api/logout', timeout: const Duration(seconds: 10));
    } catch (_) {}
  }
}
