import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../../api/komari_client.dart';
import '../../api/komari_exception.dart';
import '../../util/dates.dart';
import '../../util/json.dart';

// 远程文件管理的数据模型与接口封装，移植自 Komari/Features/Files/FilesBrowserModel.swift。
// 参数与结果字段对照官方 Web 面板与主控实现（web/rpc/jsonrpc/admin.file.go、web/filemanager/transfer.go）：
// 元数据与文件系统操作走 admin:file* JSON-RPC，文件内容走 /api/admin/client/:uuid/file/upload|download。

/// admin:fileList / fileStat / fileListRoots 返回的条目（agent 的 fileInfo，Go / Rust agent 同构）。
class FilesEntry {
  FilesEntry(this.json);

  FilesEntry.synthetic({required String path, String? name}) : json = {'path': path, 'name': ?name};

  final Map<String, dynamic> json;

  String? get name => asString(json['name']);
  String get path => asString(json['path']) ?? '';
  bool get isDirectory => asBool(json['is_dir']) ?? false;
  bool get isSymlink => asBool(json['is_symlink']) ?? false;
  int? get size => asInt(json['size']);
  int get byteSize => math.max(size ?? 0, 0);
  String? get mode => asString(json['mode']);
  String? get modeOctal => asString(json['mode_octal']);
  int? get uid => asInt(json['uid']);
  int? get gid => asInt(json['gid']);
  String? get owner => asString(json['owner']);
  String? get group => asString(json['group']);
  DateTime? get modifiedAt => parseKomariDate(json['modified_at']);
  String? get target => asString(json['target']);

  String get displayName {
    final n = name;
    if (n != null && n.isNotEmpty) return n;
    return FilesPath.basename(path);
  }

  /// Windows agent 的 uid/gid 为 -1，不支持修改所有者
  bool get supportsOwnership => (uid ?? -1) >= 0;

  /// "owner:group"，名称缺失时用数字 ID
  String? get ownership {
    final user = _accountLabel(owner, uid);
    final team = _accountLabel(group, gid);
    if (user.isEmpty && team.isEmpty) return null;
    return '$user:$team';
  }

  static String _accountLabel(String? name, int? id) {
    if (name != null && name.isNotEmpty) return name;
    if (id != null && id >= 0) return '$id';
    return '';
  }
}

/// admin:fileSearch 的单条结果：{ path, line, text?, is_dir }
class FilesSearchMatch {
  FilesSearchMatch(this.json);

  final Map<String, dynamic> json;

  String get path => asString(json['path']) ?? '';
  int? get line => asInt(json['line']);
  String? get text => asString(json['text']);
  bool get isDirectory => asBool(json['is_dir']) ?? false;
  String get id => '$path#${line ?? 0}';
}

enum FilesErrorKind {
  tooLarge,
  binary,
  notUtf8,
  invalidResponse,
  readFailed,
  invalidName,
  exists,
  sameLocation,
  invalidMode,
  ownerRequired,
  transferBusy,
}

/// 本功能自己的错误；界面按 kind 显示本地化文字。
class FilesException implements Exception {
  const FilesException(this.kind);

  final FilesErrorKind kind;

  @override
  String toString() => 'FilesException(${kind.name})';
}

/// 远程路径工具（与 Web 面板 fileManagerApi.ts 的 normalize/join/dirname/basename 一致；
/// Windows agent 会把盘符虚拟化为 /C/...，所以只需处理 POSIX 风格路径）。
abstract final class FilesPath {
  static String normalize(String value) {
    var text = value.trim().replaceAll('\\', '/');
    while (text.contains('//')) {
      text = text.replaceAll('//', '/');
    }
    if (text.length > 1 && text.endsWith('/')) text = text.substring(0, text.length - 1);
    return text.isEmpty ? '/' : text;
  }

  static String join(String directory, String name) {
    final base = normalize(directory);
    return normalize(base.endsWith('/') ? '$base$name' : '$base/$name');
  }

  static String dirname(String value) {
    final text = normalize(value);
    if (text == '/') return '/';
    final index = text.lastIndexOf('/');
    if (index <= 0) return '/';
    return text.substring(0, index);
  }

  static String basename(String value) {
    final text = normalize(value);
    if (text == '/') return '/';
    final index = text.lastIndexOf('/');
    if (index < 0) return text;
    final name = text.substring(index + 1);
    return name.isEmpty ? '/' : name;
  }

  /// 相对 root 的路径（不在 root 下时返回绝对路径）
  static String relative(String value, String root) {
    final base = normalize(root);
    final text = normalize(value);
    if (base == '/') return text.startsWith('/') ? text.substring(1) : text;
    if (text.startsWith('$base/')) return text.substring(base.length + 1);
    return text;
  }

  /// 面包屑：[(名称, 路径)]，第一个是根目录
  static List<(String, String)> crumbs(String value) {
    final result = <(String, String)>[('/', '/')];
    var current = '';
    for (final part in normalize(value).split('/')) {
      if (part.isEmpty) continue;
      current += '/$part';
      result.add((part, current));
    }
    return result;
  }
}

enum FilesSortKey { name, size, modified }

/// 文件夹在前，再按所选字段排序（名称用自然排序）
List<FilesEntry> sortFilesEntries(List<FilesEntry> entries, FilesSortKey key, bool ascending) {
  int byName(FilesEntry a, FilesEntry b) => compareAsciiLowerCaseNatural(a.displayName, b.displayName);
  final list = [...entries];
  list.sort((a, b) {
    if (a.isDirectory != b.isDirectory) return a.isDirectory ? -1 : 1;
    var result = switch (key) {
      FilesSortKey.name => byName(a, b),
      FilesSortKey.size => a.byteSize.compareTo(b.byteSize),
      FilesSortKey.modified => (a.modifiedAt ?? DateTime(0)).compareTo(b.modifiedAt ?? DateTime(0)),
    };
    if (result == 0 && key != FilesSortKey.name) result = byName(a, b);
    return ascending ? result : -result;
  });
  return list;
}

/// 待上传的本地文件（由页面从 file_picker 的结果构造，这里不依赖具体插件）
class FilesUploadSource {
  const FilesUploadSource({required this.name, required this.size, required this.openRead, required this.readAll});

  final String name;
  final int size;
  final Stream<List<int>> Function() openRead;
  final Future<Uint8List> Function() readAll;
}

typedef FilesProgress = void Function(int done, int total);

/// 主控文件接口。
class FilesApi {
  FilesApi(this.client, this.uuid);

  final KomariClient client;
  final String uuid;

  /// 在线编辑上限，等于主控 admin:fileRead 的单次上限（1 MiB）
  static const maxEditableBytes = 1 << 20;

  /// 不超过该大小的文件用单次 PUT 上传，更大的走分片上传
  static const directUploadLimit = 4 << 20;
  static const _defaultChunkSize = 8 << 20;
  static const _minChunkSize = 1 << 20;
  static const _rpcTimeout = Duration(seconds: 45);

  // MARK: JSON-RPC

  Future<dynamic> _call(String method, Map<String, dynamic> params, [Duration timeout = _rpcTimeout]) =>
      client.call(method, {'uuid': uuid, ...params}, timeout);

  Future<List<FilesEntry>> list(String path) async =>
      asList(await _call('admin:fileList', {'path': path})).map((e) => FilesEntry(asMap(e))).toList();

  Future<FilesEntry> stat(String path) async => FilesEntry(asMap(await _call('admin:fileStat', {'path': path})));

  Future<List<FilesEntry>> roots() async =>
      asList(await _call('admin:fileListRoots', const {})).map((e) => FilesEntry(asMap(e))).toList();

  Future<void> mkdir(String path, {String mode = '0755'}) => _call('admin:fileMkdir', {'path': path, 'mode': mode});

  Future<void> delete(String path) => _call('admin:fileDelete', {'path': path});

  Future<void> move(String source, String destination) =>
      _call('admin:fileMove', {'source': source, 'destination': destination});

  Future<void> copy(String source, String destination) =>
      _call('admin:fileCopy', {'source': source, 'destination': destination});

  Future<void> chmod(String path, String mode) => _call('admin:fileChmod', {'path': path, 'mode': mode});

  Future<void> chown(String path, String owner, String group) =>
      _call('admin:fileChown', {'path': path, 'owner': owner, 'group': group});

  /// 主控为搜索单独放宽到 90 秒
  Future<(List<FilesSearchMatch>, bool)> search(String path, String query, {required bool content}) async {
    final result = asMap(
      await _call('admin:fileSearch', {'path': path, 'query': query, 'content': content}, const Duration(seconds: 100)),
    );
    final matches = asList(result['matches']).map((e) => FilesSearchMatch(asMap(e))).toList();
    return (matches, asBool(result['limited']) ?? false);
  }

  /// 读取小文本文件：超过 1 MB、含 NUL 字节或不是 UTF-8 时拒绝。
  Future<String> readText(String path) async {
    final result = asMap(
      await _call('admin:fileRead', {
        'path': path,
        'offset': 0,
        'limit': maxEditableBytes,
        'encoding': 'base64',
      }, const Duration(seconds: 90)),
    );
    final total = asInt(result['total_size']);
    if (total != null && total > maxEditableBytes) throw const FilesException(FilesErrorKind.tooLarge);
    if (asBool(result['eof']) == false) throw const FilesException(FilesErrorKind.tooLarge);
    final Uint8List bytes;
    try {
      bytes = base64Decode(asString(result['content']) ?? '');
    } on FormatException {
      throw const FilesException(FilesErrorKind.invalidResponse);
    }
    if (bytes.contains(0)) throw const FilesException(FilesErrorKind.binary);
    try {
      return utf8.decode(bytes);
    } on FormatException {
      throw const FilesException(FilesErrorKind.notUtf8);
    }
  }

  /// 写入文本（主控上限 4 MiB）；空字符串会创建空文件。
  Future<void> write(String path, String content) =>
      _call('admin:fileWrite', {'path': path, 'content': content, 'encoding': 'utf8'}, const Duration(seconds: 120));

  // MARK: HTTP 传输

  String get _uploadPath => '/api/admin/client/$uuid/file/upload';

  /// 新建本次下载的临时目录；只保留最近一次下载的文件。
  static Future<Directory> prepareDownloadFolder() async {
    final temp = await getTemporaryDirectory();
    final root = Directory('${temp.path}/KomariDownloads');
    try {
      if (await root.exists()) await root.delete(recursive: true);
    } catch (_) {}
    final folder = Directory('${root.path}/${DateTime.now().microsecondsSinceEpoch}');
    await folder.create(recursive: true);
    return folder;
  }

  static final _unsafeChars = RegExp(r'[<>:"/\\|?*\x00-\x1f\x7f]');
  static final _trailingDots = RegExp(r'[. ]+$');
  static final _reservedNames = RegExp(
    r'^(con|prn|aux|nul|conin\$|conout\$|com[1-9]|lpt[1-9])(\..*)?$',
    caseSensitive: false,
  );

  /// 本地文件名（按 Windows 的规则，其他平台同样可用）：替换 `<>:"/\|?*` 和控制字符，
  /// 去掉结尾的点和空格，CON、NUL、COM1 等设备名前加 _，不会返回空名
  static String safeFileName(String name) {
    final cleaned = name.replaceAll(_unsafeChars, '_').trim().replaceFirst(_trailingDots, '');
    if (cleaned.isEmpty) return 'download';
    return _reservedNames.hasMatch(cleaned) ? '_$cleaned' : cleaned;
  }

  /// 把下载好的临时文件复制到 folder，同名文件不覆盖（改名为「名称 (1).扩展名」），返回保存后的文件
  static Future<List<File>> saveCopies(List<File> files, Directory folder) async {
    await folder.create(recursive: true);
    final saved = <File>[];
    for (final file in files) {
      final name = safeFileName(file.uri.pathSegments.last);
      final dot = name.lastIndexOf('.');
      final stem = dot > 0 ? name.substring(0, dot) : name;
      final ext = dot > 0 ? name.substring(dot) : '';
      var target = File('${folder.path}${Platform.pathSeparator}$name');
      for (var i = 1; await target.exists(); i++) {
        target = File('${folder.path}${Platform.pathSeparator}$stem ($i)$ext');
      }
      saved.add(await file.copy(target.path));
    }
    return saved;
  }

  /// GET /api/admin/client/:uuid/file/download?path=… 下载到 folder，文件名保持原名。
  Future<File> download(
    String path,
    String name,
    Directory folder, {
    required FilesProgress onProgress,
    required CancelToken cancelToken,
  }) async {
    final destination = File('${folder.path}/${safeFileName(name)}');
    final Response<dynamic> response;
    try {
      response = await client.dio.downloadUri(
        client.url('/api/admin/client/$uuid/file/download', {'path': path}),
        destination.path,
        cancelToken: cancelToken,
        onReceiveProgress: onProgress,
        options: Options(headers: client.authHeaders, receiveTimeout: const Duration(seconds: 120)),
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      throw KomariException(KomariErrorKind.network, e.message ?? e.error?.toString() ?? e.type.name);
    }
    final status = response.statusCode ?? 0;
    if (status < 200 || status >= 300) {
      var message = '';
      try {
        message = KomariClient.errorMessage(await destination.readAsString());
      } catch (_) {}
      try {
        await destination.delete();
      } catch (_) {}
      if (status == 401) throw KomariException.unauthorized(message);
      throw KomariException(KomariErrorKind.http, message.isEmpty ? 'HTTP $status' : message, code: status);
    }
    return destination;
  }

  /// 上传本地文件到 remotePath：小文件 PUT ?path=（原始请求体），大文件走 init / chunk / merge 分片上传。
  /// 反向代理拒绝请求体（413，或直接断开连接）时改用更小的分片重试，与 Web 面板的自适应策略一致。
  Future<void> upload(
    FilesUploadSource source,
    String remotePath, {
    required FilesProgress onProgress,
    required CancelToken cancelToken,
  }) async {
    final size = source.size;
    var chunkSize = _defaultChunkSize;
    if (size <= directUploadLimit) {
      try {
        await _directUpload(source, remotePath, onProgress, cancelToken);
        return;
      } on _BodyRejected catch (e) {
        final next = _smallerChunk(e.size);
        if (next == null) throw e.error;
        chunkSize = next;
        onProgress(0, size);
      }
    }
    while (true) {
      try {
        await _chunkedUpload(source, remotePath, chunkSize, onProgress, cancelToken);
        return;
      } on _BodyRejected catch (e) {
        final next = _smallerChunk(math.min(e.size, chunkSize));
        if (next == null) throw e.error;
        chunkSize = next;
        onProgress(0, size);
      }
    }
  }

  /// 单次 PUT 整个文件。413 或连接被断开时抛出 [_BodyRejected]，由调用方改走分片上传。
  Future<void> _directUpload(
    FilesUploadSource source,
    String remotePath,
    FilesProgress onProgress,
    CancelToken cancelToken,
  ) async {
    final Uint8List data;
    try {
      data = await source.readAll();
    } catch (_) {
      throw const FilesException(FilesErrorKind.readFailed);
    }
    onProgress(0, data.length);
    try {
      await client.send<String>(
        'PUT',
        _uploadPath,
        query: {'path': remotePath},
        data: data,
        headers: {'Content-Type': 'application/octet-stream'},
        responseType: ResponseType.plain,
        timeout: const Duration(seconds: 120),
        cancelToken: cancelToken,
        onSendProgress: (sent, _) => onProgress(math.min(sent, data.length), data.length),
      );
    } on KomariException catch (e) {
      if (_isTooLarge(e) || e.kind == KomariErrorKind.network) throw _BodyRejected(data.length, e);
      rethrow;
    }
    onProgress(data.length, data.length);
  }

  static bool _isTooLarge(KomariException e) => e.kind == KomariErrorKind.http && e.code == 413;

  /// 比被拒绝的请求体小的分片：取一半并按 1 MiB 向下对齐，不小于 1 MiB；已经不大于 1 MiB 时返回 null
  static int? _smallerChunk(int rejected) {
    if (rejected <= _minChunkSize) return null;
    return math.max(_minChunkSize, rejected ~/ 2 ~/ _minChunkSize * _minChunkSize);
  }

  Future<void> _chunkedUpload(
    FilesUploadSource source,
    String remotePath,
    int requested,
    FilesProgress onProgress,
    CancelToken cancelToken,
  ) async {
    final size = source.size;
    final session = await _uploadControl('init', {
      'path': remotePath,
      'size': size,
      'chunk_size': requested,
    }, cancelToken);
    if (asBool(session['complete']) == true) {
      onProgress(size, size);
      return;
    }
    final uploadId = asString(session['upload_id']) ?? '';
    if (uploadId.isEmpty) throw const FilesException(FilesErrorKind.invalidResponse);
    var chunkSize = asInt(session['chunk_size']) ?? 0;
    if (chunkSize <= 0) chunkSize = requested;
    var count = asInt(session['chunk_count']) ?? 0;
    if (count <= 0) count = (size + chunkSize - 1) ~/ chunkSize;

    final reader = _ChunkReader(source.openRead());
    try {
      for (var index = 0; index < count; index++) {
        if (cancelToken.isCancelled) {
          throw DioException.requestCancelled(requestOptions: RequestOptions(), reason: cancelToken.cancelError);
        }
        final offset = index * chunkSize;
        final length = math.min(chunkSize, size - offset);
        final Uint8List data;
        try {
          data = await reader.read(length);
        } catch (_) {
          throw const FilesException(FilesErrorKind.readFailed);
        }
        if (data.length != length) throw const FilesException(FilesErrorKind.readFailed);
        await _sendChunk(
          uploadId,
          index,
          data,
          cancelToken,
          (sent) => onProgress(offset + math.min(sent, length), size),
        );
        onProgress(offset + length, size);
      }
      await _uploadControl('merge', {'upload_id': uploadId}, cancelToken);
    } catch (_) {
      unawaited(_cancelUpload(uploadId));
      rethrow;
    } finally {
      unawaited(reader.cancel());
    }
  }

  /// 分片请求体为原始字节（POST；PUT 在主控里表示整文件直传）。可重试的错误最多重试 2 次。
  /// 413，或重试用尽后仍是连接 / 网关错误（有的代理遇到过大的请求体直接断开），抛出 [_BodyRejected] 以缩小分片。
  Future<void> _sendChunk(
    String uploadId,
    int index,
    Uint8List data,
    CancelToken cancelToken,
    void Function(int sent) onSent,
  ) async {
    var attempt = 0;
    while (true) {
      try {
        await client.send<String>(
          'POST',
          _uploadPath,
          query: {'operation': 'chunk', 'upload_id': uploadId, 'chunk_index': '$index'},
          data: data,
          headers: {'Content-Type': 'application/octet-stream'},
          responseType: ResponseType.plain,
          timeout: const Duration(seconds: 300),
          cancelToken: cancelToken,
          onSendProgress: (sent, _) => onSent(sent),
        );
        return;
      } on KomariException catch (e) {
        if (_isTooLarge(e)) throw _BodyRejected(data.length, e);
        if (attempt >= 2 && _isTransportError(e)) throw _BodyRejected(data.length, e);
        if (attempt >= 2 || !_isRetryable(e)) rethrow;
        attempt++;
        await Future<void>.delayed(Duration(milliseconds: 500 * (1 << attempt)));
        if (cancelToken.isCancelled) rethrow;
      }
    }
  }

  static bool _isRetryable(KomariException error) {
    switch (error.kind) {
      case KomariErrorKind.http:
        final lower = error.message.toLowerCase();
        if (lower.contains('unsupported') || lower.contains('does not support') || lower.contains('disabled')) {
          return false;
        }
        return const [408, 425, 429, 500, 502, 503, 504].contains(error.code);
      case KomariErrorKind.network:
        return true;
      default:
        return false;
    }
  }

  /// 与 Web 面板 isChunkTransportError 一致：网络错误或 408 / 502 / 504
  static bool _isTransportError(KomariException error) =>
      error.kind == KomariErrorKind.network ||
      (error.kind == KomariErrorKind.http && const [408, 502, 504].contains(error.code));

  /// 分片上传的控制请求（init / merge），响应为 { status, message, data }
  Future<Map<String, dynamic>> _uploadControl(
    String operation,
    Map<String, dynamic> body,
    CancelToken? cancelToken,
  ) async {
    final response = await client.send<String>(
      'POST',
      _uploadPath,
      query: {'operation': operation},
      data: jsonEncode(body),
      headers: {'Content-Type': 'application/json'},
      responseType: ResponseType.plain,
      timeout: const Duration(seconds: 120),
      cancelToken: cancelToken,
    );
    final Map<String, dynamic> envelope;
    try {
      envelope = asMap(jsonDecode(response.data ?? ''));
    } catch (e) {
      throw KomariException(KomariErrorKind.decoding, e.toString());
    }
    final status = asString(envelope['status']);
    if (status != null && status != 'success') {
      throw KomariException(KomariErrorKind.http, asString(envelope['message']) ?? status, code: 200);
    }
    return asMap(envelope['data']);
  }

  /// 失败或取消时通知主控清理分片会话（不随当前任务取消）
  Future<void> _cancelUpload(String uploadId) async {
    try {
      await client.send<String>(
        'POST',
        _uploadPath,
        query: {'operation': 'cancel', 'upload_id': uploadId},
        responseType: ResponseType.plain,
        timeout: const Duration(seconds: 30),
      );
    } catch (_) {}
  }
}

/// 请求体被拒绝（413 或连接被断开）：size 为被拒绝的请求体大小，error 为原始错误
class _BodyRejected implements Exception {
  const _BodyRejected(this.size, this.error);

  final int size;
  final KomariException error;
}

/// 从字节流里按需取出定长的分片
class _ChunkReader {
  _ChunkReader(Stream<List<int>> stream) : _iterator = StreamIterator(stream);

  final StreamIterator<List<int>> _iterator;
  Uint8List _pending = Uint8List(0);
  int _offset = 0;

  Future<Uint8List> read(int length) async {
    final builder = BytesBuilder(copy: false);
    var need = length;
    while (need > 0) {
      if (_offset >= _pending.length) {
        if (!await _iterator.moveNext()) break;
        final chunk = _iterator.current;
        _pending = chunk is Uint8List ? chunk : Uint8List.fromList(chunk);
        _offset = 0;
        continue;
      }
      final take = math.min(need, _pending.length - _offset);
      builder.add(Uint8List.sublistView(_pending, _offset, _offset + take));
      _offset += take;
      need -= take;
    }
    return builder.takeBytes();
  }

  Future<void> cancel() => _iterator.cancel();
}
