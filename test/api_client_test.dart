import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komari/api/komari_client.dart';
import 'package:komari/api/komari_exception.dart';
import 'package:komari/features/files/files_api.dart';
import 'package:komari/models/instance.dart';

/// 本地假主控：只实现测试用到的接口
class _FakePanel {
  late HttpServer server;
  bool stepUpGranted = false;

  /// 上传请求体超过该大小时回 413（resetOverLimit 时直接断开连接，模拟不回 413 的代理）
  int? uploadLimit;
  bool resetOverLimit = false;
  final requests =
      <({String method, String path, Map<String, String> query, Map<String, String> headers, String body, int size})>[];

  String get base => 'http://127.0.0.1:${server.port}';

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(_handle);
  }

  Future<void> _handle(HttpRequest request) async {
    final bytes = await request.fold(BytesBuilder(copy: false), (b, d) => b..add(d)).then((b) => b.takeBytes());
    final body = utf8.decode(bytes, allowMalformed: true);
    final headers = <String, String>{};
    request.headers.forEach((name, values) => headers[name] = values.join(','));
    requests.add((
      method: request.method,
      path: request.uri.path,
      query: request.uri.queryParameters,
      headers: headers,
      body: body,
      size: bytes.length,
    ));
    final response = request.response;
    void json(int status, Object value) {
      response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(value));
    }

    switch (request.uri.path) {
      case '/api/rpc2' || '/sub/api/rpc2':
        final rpc = jsonDecode(body) as Map<String, dynamic>;
        final id = rpc['id'];
        switch (rpc['method']) {
          case 'common:getNodes':
            json(200, {
              'jsonrpc': '2.0',
              'id': id,
              'result': {
                'u1': {'uuid': 'u1', 'name': 'Bravo', 'weight': 2},
                'u2': {'uuid': 'u2', 'name': 'Alpha', 'weight': 1},
                'u3': {'uuid': 'u3', 'name': 'Charlie', 'weight': 1},
              },
            });
          case 'test:echo':
            json(200, {'jsonrpc': '2.0', 'id': id, 'result': rpc['params']});
          case 'test:big':
            json(200, {'jsonrpc': '2.0', 'id': id, 'result': 'x' * 100000});
          case 'test:secret':
            json(401, {'status': 'error', 'message': 'Unauthorized.'});
          case 'admin:fileDelete' || 'admin:exec':
            if (stepUpGranted) {
              json(200, {
                'jsonrpc': '2.0',
                'id': id,
                'result': {'ok': true},
              });
            } else {
              json(200, {
                'jsonrpc': '2.0',
                'id': id,
                'error': {'code': -32041, 'message': '2FA code is required'},
              });
            }
          default:
            json(200, {
              'jsonrpc': '2.0',
              'id': id,
              'error': {'code': -32601, 'message': 'Method not found'},
            });
        }
      case '/api/login':
        final login = jsonDecode(body) as Map<String, dynamic>;
        if (login['password'] != 'pw') {
          json(401, {'status': 'error', 'message': 'Invalid credentials'});
        } else if (login['username'] == 'otp' && login['2fa_code'] == null) {
          json(200, {'requires_2fa': true, 'message': '2FA code is required'});
        } else {
          response.headers.add(HttpHeaders.setCookieHeader, 'session_token=tok123; Path=/; HttpOnly');
          json(200, {'status': 'success'});
        }
      case '/api/logout':
        json(200, {'status': 'success'});
      case '/api/admin/2fa/verify':
        final code = (jsonDecode(body) as Map<String, dynamic>)['code'];
        if (code == '123456') {
          stepUpGranted = true;
          json(200, {
            'status': 'success',
            'data': {'verified': true},
          });
        } else {
          json(401, {'status': 'error', 'message': 'Invalid 2FA code'});
        }
      case '/api/admin/client/u1/file/upload':
        final limit = uploadLimit;
        if (!stepUpGranted) {
          json(401, {'status': 'error', 'message': '2FA code is required'});
        } else if (limit != null && bytes.length > limit) {
          if (resetOverLimit) {
            (await response.detachSocket(writeHeaders: false)).destroy();
            return;
          }
          response
            ..statusCode = 413
            ..write('<html><center>413 Request Entity Too Large</center></html>');
        } else if (request.uri.queryParameters['operation'] == 'init') {
          final init = jsonDecode(body) as Map<String, dynamic>;
          final size = init['size'] as int;
          final chunk = init['chunk_size'] as int;
          json(200, {
            'status': 'success',
            'data': {'upload_id': 'up1', 'chunk_size': chunk, 'chunk_count': (size + chunk - 1) ~/ chunk},
          });
        } else {
          json(200, {'status': 'success', 'data': {}});
        }
      case '/api/text':
        response
          ..statusCode = 500
          ..write('boom');
      default:
        response.statusCode = 404;
    }
    await response.close();
  }
}

void main() {
  final panel = _FakePanel();

  setUpAll(panel.start);
  tearDownAll(() => panel.server.close(force: true));
  setUp(panel.requests.clear);

  KomariClient client(AuthMode mode, {String? credential, String path = ''}) => KomariClient(
    instance: Instance(id: 'i', name: 'i', baseUrl: '${panel.base}$path', authMode: mode),
    credential: credential,
  );

  group('urls', () {
    test('normalizeBaseUrl', () {
      expect(KomariClient.normalizeBaseUrl('example.com/')?.toString(), 'https://example.com');
      expect(KomariClient.normalizeBaseUrl(' http://1.2.3.4:25774// ')?.toString(), 'http://1.2.3.4:25774');
      expect(KomariClient.normalizeBaseUrl(''), isNull);
      expect(KomariClient.normalizeBaseUrl('https://'), isNull);
    });

    test('base path, origin and websocket url', () {
      final c = KomariClient(
        instance: const Instance(
          id: 'i',
          name: 'i',
          baseUrl: 'https://[2001:db8::1]:8443/komari/',
          authMode: AuthMode.guest,
        ),
      );
      expect(c.url('/api/rpc2').path, '/komari/api/rpc2');
      expect(c.origin, 'https://[2001:db8::1]:8443');
      expect(c.webSocketUrl('/api/admin/client/x/terminal').scheme, 'wss');
    });

    test('auth headers per mode', () {
      expect(client(AuthMode.apiKey, credential: 'k').authHeaders['Authorization'], 'Bearer k');
      expect(client(AuthMode.password, credential: 't').authHeaders['Cookie'], 'session_token=t');
      final guest = client(AuthMode.guest, credential: 'ignored').authHeaders;
      expect(guest.containsKey('Authorization') || guest.containsKey('Cookie'), isFalse);
      expect(guest['Origin'], panel.base);
    });
  });

  group('json-rpc', () {
    test('sends a JSON-RPC 2.0 body with auth and origin', () async {
      final result = await client(AuthMode.apiKey, credential: 'key1').call('test:echo', {'a': 1});
      expect(result, {'a': 1});
      final request = panel.requests.single;
      expect(request.method, 'POST');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['jsonrpc'], '2.0');
      expect(body['method'], 'test:echo');
      expect(request.headers['authorization'], 'Bearer key1');
      expect(request.headers['origin'], panel.base);
      expect(request.headers['content-type'], startsWith('application/json'));
    });

    test('panel under a sub path', () async {
      expect(await client(AuthMode.guest, path: '/sub/').call('test:echo', {'b': 2}), {'b': 2});
      expect(panel.requests.single.path, '/sub/api/rpc2');
    });

    test('nodes sort by weight, then name', () async {
      final nodes = await client(AuthMode.guest).nodes();
      expect(nodes.map((n) => n.displayName), ['Alpha', 'Charlie', 'Bravo']);
    });

    test('method not found is "unsupported"', () async {
      await expectLater(
        client(AuthMode.guest).call('admin:nothing'),
        throwsA(isA<KomariException>().having((e) => e.isUnsupported, 'isUnsupported', isTrue)),
      );
    });

    test('401 is unauthorized with the panel message', () async {
      await expectLater(
        client(AuthMode.password, credential: 'old').call('test:secret'),
        throwsA(
          isA<KomariException>()
              .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)
              .having((e) => e.message, 'message', 'Unauthorized.'),
        ),
      );
    });

    test('large results decode on another isolate', () async {
      final result = await client(AuthMode.guest).call('test:big');
      expect((result as String).length, 100000);
    });
  });

  group('http', () {
    test('plain-text error bodies become the message', () async {
      await expectLater(
        client(AuthMode.guest).send<String>('GET', '/api/text'),
        throwsA(
          isA<KomariException>()
              .having((e) => e.kind, 'kind', KomariErrorKind.http)
              .having((e) => e.code, 'code', 500)
              .having((e) => e.message, 'message', 'boom'),
        ),
      );
    });

    test('unreachable panel is a network error', () async {
      final dead = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = dead.port;
      await dead.close();
      final c = KomariClient(
        instance: Instance(id: 'i', name: 'i', baseUrl: 'http://127.0.0.1:$port', authMode: AuthMode.guest),
      );
      await expectLater(
        c.call('common:getNodes'),
        throwsA(isA<KomariException>().having((e) => e.kind, 'kind', KomariErrorKind.network)),
      );
    });

    test('errorMessage reads message, error.message and error', () {
      expect(KomariClient.errorMessage('{"message":"a"}'), 'a');
      expect(
        KomariClient.errorMessage({
          'error': {'message': 'b'},
        }),
        'b',
      );
      expect(KomariClient.errorMessage({'error': 'c'}), 'c');
      expect(KomariClient.errorMessage(utf8.encode('plain')), 'plain');
      expect(KomariClient.errorMessage(null), '');
    });
  });

  group('2fa step-up', () {
    tearDown(() {
      KomariClient.stepUpHandler = null;
      panel.stepUpGranted = false;
    });

    KomariClient sessionClient() => KomariClient(
      instance: Instance(id: 'i', name: 'n', baseUrl: panel.base, authMode: AuthMode.password),
      credential: 'tok123',
    );

    test('rpc: prompts, verifies, retries once', () async {
      var prompts = 0;
      KomariClient.stepUpHandler = (client) async {
        prompts++;
        await client.verifyStepUp('123456');
        return true;
      };
      final result = await sessionClient().call('admin:fileDelete', {'uuid': 'u1', 'path': '/tmp/x'});
      expect(result, {'ok': true});
      expect(prompts, 1);
      expect(panel.requests.where((r) => r.path == '/api/admin/2fa/verify').length, 1);
    });

    test('http 401 with the 2FA message is not "unauthorized" and retries', () async {
      KomariClient.stepUpHandler = (client) async {
        await client.verifyStepUp('123456');
        return true;
      };
      final response = await sessionClient().send<String>(
        'PUT',
        '/api/admin/client/u1/file/upload',
        data: [1, 2, 3],
        responseType: ResponseType.plain,
      );
      expect(response.statusCode, 200);
    });

    test('cancelled prompt rethrows; exec keeps its own flow', () async {
      var prompts = 0;
      KomariClient.stepUpHandler = (_) async {
        prompts++;
        return false;
      };
      final client = sessionClient();
      await expectLater(
        client.call('admin:fileDelete'),
        throwsA(isA<KomariException>().having((e) => e.isStepUpRequired, 'isStepUpRequired', true)),
      );
      expect(prompts, 1);
      await expectLater(client.call('admin:exec'), throwsA(isA<KomariException>()));
      expect(prompts, 1);
    });

    test('api keys are never prompted', () async {
      var prompts = 0;
      KomariClient.stepUpHandler = (_) async {
        prompts++;
        return true;
      };
      final client = KomariClient(
        instance: Instance(id: 'i', name: 'n', baseUrl: panel.base, authMode: AuthMode.apiKey),
        credential: 'key',
      );
      await expectLater(client.call('admin:fileDelete'), throwsA(isA<KomariException>()));
      expect(prompts, 0);
    });
  });

  group('files', () {
    const mib = 1 << 20;

    setUp(() => panel.stepUpGranted = true);
    tearDown(() {
      panel
        ..stepUpGranted = false
        ..uploadLimit = null
        ..resetOverLimit = false;
    });

    FilesUploadSource source(int size) {
      final bytes = Uint8List(size)..fillRange(0, size, 0x41);
      return FilesUploadSource(
        name: 'a.bin',
        size: size,
        openRead: () =>
            Stream.fromIterable([for (var i = 0; i < size; i += 300000) bytes.sublist(i, (i + 300000).clamp(0, size))]),
        readAll: () async => bytes,
      );
    }

    Future<void> upload(int size) => FilesApi(
      client(AuthMode.apiKey, credential: 'k'),
      'u1',
    ).upload(source(size), '/tmp/a.bin', onProgress: (_, _) {}, cancelToken: CancelToken());

    /// 上传接口收到的请求（不含失败后异步发出的 cancel）：(操作, 请求体大小)
    List<(String, int)> uploads() => [
      for (final r in panel.requests)
        if (r.path == '/api/admin/client/u1/file/upload' && r.query['operation'] != 'cancel')
          (r.query['operation'] ?? r.method, r.size),
    ];

    for (final reset in [false, true]) {
      test('single PUT rejected (${reset ? 'connection reset' : '413'}) falls back to smaller chunks', () async {
        panel
          ..uploadLimit = 1536 * 1024
          ..resetOverLimit = reset;
        await upload(3 * mib);
        final ops = uploads();
        expect(ops.map((u) => u.$1), ['PUT', 'init', 'chunk', 'chunk', 'chunk', 'merge']);
        expect(
          [
            for (final (op, size) in ops)
              if (op != 'init' && op != 'merge') size,
          ],
          [3 * mib, mib, mib, mib],
        );
      });
    }

    test('a chunk rejected with 413 is split', () async {
      panel.uploadLimit = 3 * mib;
      await upload(6 * mib);
      final chunks = [
        for (final (op, size) in uploads())
          if (op == 'chunk') size,
      ];
      expect(chunks, [6 * mib, 3 * mib, 3 * mib]);
      expect(uploads().last.$1, 'merge');
    });

    test('a chunk whose connection keeps resetting is split after the retries', () async {
      panel
        ..uploadLimit = 4 * mib
        ..resetOverLimit = true;
      await upload(6 * mib);
      final chunks = [
        for (final (op, size) in uploads())
          if (op == 'chunk') size,
      ];
      expect(chunks, [6 * mib, 6 * mib, 6 * mib, 3 * mib, 3 * mib]);
      expect(uploads().last.$1, 'merge');
    });

    test('gives up with the 413 once chunks are at the minimum', () async {
      panel.uploadLimit = 512 * 1024;
      await expectLater(upload(3 * mib), throwsA(isA<KomariException>().having((e) => e.code, 'code', 413)));
      expect(uploads().where((u) => u.$1 == 'chunk').map((u) => u.$2), [mib]);
    });

    test('safeFileName', () {
      expect(FilesApi.safeFileName('a?b.log'), 'a_b.log');
      expect(FilesApi.safeFileName('x|y'), 'x_y');
      expect(FilesApi.safeFileName('"q"'), '_q_');
      expect(FilesApi.safeFileName(r'<a>:b*c/d\e'), '_a__b_c_d_e');
      expect(FilesApi.safeFileName('tab\there\x01'), 'tab_here_');
      expect(FilesApi.safeFileName('name. . '), 'name');
      expect(FilesApi.safeFileName('con.txt'), '_con.txt');
      expect(FilesApi.safeFileName('CON'), '_CON');
      expect(FilesApi.safeFileName('Lpt9.tar.gz'), '_Lpt9.tar.gz');
      expect(FilesApi.safeFileName('com10.txt'), 'com10.txt');
      expect(FilesApi.safeFileName('console.log'), 'console.log');
      expect(FilesApi.safeFileName('..'), 'download');
      expect(FilesApi.safeFileName('  '), 'download');
      expect(FilesApi.safeFileName('报告 v2.pdf'), '报告 v2.pdf');
    });

    test('saveCopies keeps existing files', () async {
      final temp = await Directory.systemTemp.createTemp('komari_files_test');
      addTearDown(() => temp.delete(recursive: true));
      final source = await File('${temp.path}/a.txt').writeAsString('x');
      final target = Directory('${temp.path}/out');
      final first = await FilesApi.saveCopies([source], target);
      final second = await FilesApi.saveCopies([source], target);
      expect(first.single.uri.pathSegments.last, 'a.txt');
      expect(second.single.uri.pathSegments.last, 'a (1).txt');
      expect(await second.single.readAsString(), 'x');
    });
  });

  group('login', () {
    test('returns the session cookie', () async {
      final token = await KomariClient.login(baseUri: Uri.parse(panel.base), username: 'admin', password: 'pw');
      expect(token, 'tok123');
    });

    test('asks for a 2FA code, then accepts it', () async {
      await expectLater(
        KomariClient.login(baseUri: Uri.parse(panel.base), username: 'otp', password: 'pw'),
        throwsA(isA<KomariException>().having((e) => e.isTwoFactorRequired, 'isTwoFactorRequired', isTrue)),
      );
      final token = await KomariClient.login(
        baseUri: Uri.parse(panel.base),
        username: 'otp',
        password: 'pw',
        otp: '123456',
      );
      expect(token, 'tok123');
      expect(jsonDecode(panel.requests.last.body)['2fa_code'], '123456');
    });

    test('wrong password carries the panel message', () async {
      await expectLater(
        KomariClient.login(baseUri: Uri.parse(panel.base), username: 'admin', password: 'nope'),
        throwsA(isA<KomariException>().having((e) => e.message, 'message', 'Invalid credentials')),
      );
    });

    test('logout is a GET with the session cookie', () async {
      await client(AuthMode.password, credential: 'tok123').logout();
      final request = panel.requests.single;
      expect((request.method, request.path), ('GET', '/api/logout'));
      expect(request.headers['cookie'], 'session_token=tok123');
    });

    test('sessionToken parses Set-Cookie', () {
      expect(KomariClient.sessionToken(['a=b; Path=/', 'session_token=xyz; HttpOnly']), 'xyz');
      expect(KomariClient.sessionToken(['a=b']), isNull);
    });
  });
}
