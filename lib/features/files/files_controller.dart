import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../api/komari_client.dart';
import '../../api/komari_exception.dart';
import 'files_api.dart';

enum FilesTransferKind { upload, download }

/// 正在进行的上传 / 下载
class FilesTransfer {
  FilesTransfer({required this.kind, required this.name, this.index = 1, this.count = 1, this.total = 0});

  final FilesTransferKind kind;
  String name;
  int index;
  int count;
  int sent = 0;
  int total;

  /// 进度 0~1；总大小未知时为 null
  double? get fraction => total > 0 ? (sent / total).clamp(0.0, 1.0) : null;
}

/// 文件浏览器的状态与操作，移植自 FilesBrowserModel.swift。
class FilesController extends ChangeNotifier {
  FilesController({required this.client, required this.uuid}) : api = FilesApi(client, uuid);

  final KomariClient client;
  final String uuid;
  final FilesApi api;

  /// 操作失败时由页面弹出提示
  void Function(Object error)? onError;

  String path = '';
  List<FilesEntry> _entries = const [];
  bool loading = false;
  Object? loadError;
  bool busy = false;

  FilesSortKey sortKey = FilesSortKey.name;
  bool ascending = true;

  String query = '';
  bool searchContent = false;
  List<FilesSearchMatch>? searchResults;
  bool searchLimited = false;
  bool searching = false;

  /// 多选模式与已选路径
  bool selecting = false;
  final Set<String> selected = {};

  FilesTransfer? transfer;
  CancelToken? _transferToken;

  bool _started = false;
  bool _resolvedStart = false;
  bool _disposed = false;
  int _loadGeneration = 0;
  int _searchGeneration = 0;

  List<FilesEntry> get entries => _entries;

  List<FilesEntry>? _sorted;

  /// 排序后的当前目录（缓存到目录内容或排序方式变化为止）
  List<FilesEntry> get sortedEntries => _sorted ??= sortFilesEntries(_entries, sortKey, ascending);

  /// 排序后的当前目录；有搜索词时只保留名称匹配的条目
  List<FilesEntry> get visibleEntries {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return sortedEntries;
    return sortedEntries.where((e) => e.displayName.toLowerCase().contains(q)).toList();
  }

  List<FilesEntry> get selectedEntries => _entries.where((e) => selected.contains(e.path)).toList();

  bool get atRoot => path.isEmpty || path == '/';

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _transferToken?.cancel();
    super.dispose();
  }

  void _report(Object error) {
    if (_isCancel(error) || _disposed) return;
    onError?.call(error);
  }

  static bool _isCancel(Object error) => error is DioException && CancelToken.isCancel(error);

  // MARK: 加载与导航

  /// 起始目录：用户主目录（agent 会把 ~ 解析成绝对路径），失败时用 fileListRoots 的第一个根，最后退回 /。
  Future<void> start() async {
    if (_started) return;
    _started = true;
    loading = true;
    _notify();
    var target = '/';
    try {
      final home = await api.stat('~');
      if (home.isDirectory && home.path.isNotEmpty) target = home.path;
    } catch (e) {
      if (_isAgentUnavailable(e)) {
        path = '/';
        loadError = e;
        loading = false;
        _notify();
        return;
      }
      try {
        final roots = await api.roots();
        if (roots.isNotEmpty && roots.first.path.isNotEmpty) target = roots.first.path;
      } catch (_) {}
    }
    _resolvedStart = true;
    await load(target);
  }

  /// 节点离线、agent 不支持、超时或无权限时不再尝试其他起始目录，直接显示主控的错误信息。
  static bool _isAgentUnavailable(Object error) {
    if (error is! KomariException) return false;
    switch (error.kind) {
      case KomariErrorKind.rpc:
        // -32051 Unavailable（离线）、-32050 Unimplemented、-32011 DeadlineExceeded、-32041 PermissionDenied
        return const [-32051, -32050, -32011, -32041].contains(error.code);
      case KomariErrorKind.unauthorized:
      case KomariErrorKind.http:
      case KomariErrorKind.network:
      case KomariErrorKind.invalidUrl:
        return true;
      default:
        return false;
    }
  }

  Future<void> load(String target) async {
    final normalized = FilesPath.normalize(target);
    final generation = ++_loadGeneration;
    loading = true;
    _notify();
    try {
      final items = await api.list(normalized);
      if (generation != _loadGeneration) return;
      if (path != normalized) {
        selected.clear();
        selecting = false;
      } else {
        final paths = items.map((e) => e.path).toSet();
        selected.removeWhere((p) => !paths.contains(p));
      }
      _entries = items;
      _sorted = null;
      path = normalized;
      loadError = null;
    } catch (e) {
      if (generation != _loadGeneration) return;
      if (path.isEmpty || path == normalized) {
        path = normalized;
        loadError = e;
      } else {
        // 进入其他目录失败：留在当前目录，弹出错误
        _report(e);
      }
    } finally {
      if (generation == _loadGeneration) {
        loading = false;
        _notify();
      }
    }
  }

  Future<void> reload() async {
    if (!_resolvedStart) {
      _started = false;
      await start();
    } else {
      await load(path);
    }
  }

  /// 搜索框被清空的次数；页面用它重建搜索框（FlClash 的 Scaffold 没有清空搜索框的接口）
  int searchEpoch = 0;

  /// 离开当前目录时清掉搜索词与结果（与 Swift 版 navigate 的 resetText 一致）
  void _resetSearch() {
    if (query.isNotEmpty) {
      query = '';
      searchEpoch++;
    }
    clearSearchResults(notify: false);
  }

  void navigate(String target) {
    _resetSearch();
    unawaited(load(target));
  }

  void goUp() {
    if (atRoot) return;
    navigate(FilesPath.dirname(path));
  }

  /// 跳转到输入的路径（支持 ~）：先 fileStat 取得绝对路径，是文件则打开其所在目录。
  Future<void> goTo(String text) async {
    final target = text.trim();
    if (target.isEmpty) return;
    busy = true;
    _notify();
    try {
      final entry = await api.stat(target);
      _resetSearch();
      await load(entry.isDirectory ? entry.path : FilesPath.dirname(entry.path));
    } catch (e) {
      _report(e);
    } finally {
      busy = false;
      _notify();
    }
  }

  void setSort(FilesSortKey key) {
    sortKey = key;
    _sorted = null;
    _notify();
  }

  void setAscending(bool value) {
    ascending = value;
    _sorted = null;
    _notify();
  }

  // MARK: 搜索

  void setQuery(String value) {
    if (value == query) return;
    query = value;
    // 搜索词变化后，旧的递归搜索结果作废
    clearSearchResults(notify: false);
    _notify();
  }

  void setSearchContent(bool value) {
    if (value == searchContent) return;
    searchContent = value;
    final rerun = searchResults != null || searching;
    clearSearchResults(notify: false);
    _notify();
    if (rerun) runSearch();
  }

  /// 在当前目录及子目录中搜索（admin:fileSearch）
  void runSearch() {
    final q = query.trim();
    if (q.isEmpty || path.isEmpty) {
      clearSearchResults();
      return;
    }
    final generation = ++_searchGeneration;
    final root = path;
    searching = true;
    searchResults = null;
    searchLimited = false;
    _notify();
    unawaited(() async {
      try {
        final (matches, limited) = await api.search(root, q, content: searchContent);
        if (generation != _searchGeneration) return;
        searchResults = matches;
        searchLimited = limited;
      } catch (e) {
        if (generation != _searchGeneration) return;
        _report(e);
      }
      if (generation == _searchGeneration) {
        searching = false;
        _notify();
      }
    }());
  }

  void clearSearchResults({bool notify = true}) {
    _searchGeneration++;
    searchResults = null;
    searchLimited = false;
    searching = false;
    if (notify) _notify();
  }

  // MARK: 多选

  void startSelecting([String? initial]) {
    selecting = true;
    if (initial != null) selected.add(initial);
    _notify();
  }

  void stopSelecting() {
    selecting = false;
    selected.clear();
    _notify();
  }

  void toggleSelected(String entryPath) {
    if (!selected.remove(entryPath)) selected.add(entryPath);
    _notify();
  }

  void selectAll() {
    final visible = visibleEntries.map((e) => e.path);
    if (visible.every(selected.contains)) {
      selected.removeAll(visible);
    } else {
      selected.addAll(visible);
    }
    _notify();
  }

  // MARK: 文件操作

  /// 执行写操作，结束后刷新当前目录；全部成功返回 true
  Future<bool> _perform(Future<void> Function() work) async {
    busy = true;
    _notify();
    var ok = true;
    try {
      await work();
    } catch (e) {
      ok = false;
      _report(e);
    }
    busy = false;
    _notify();
    if (path.isNotEmpty) await load(path);
    return ok;
  }

  String _validName(String text) {
    final name = text.trim();
    if (name.isEmpty || name.contains('/') || name == '.' || name == '..') {
      throw const FilesException(FilesErrorKind.invalidName);
    }
    return name;
  }

  Future<bool> createFolder(String text) => _perform(() async {
        await api.mkdir(FilesPath.join(path, _validName(text)));
      });

  Future<bool> createFile(String text) => _perform(() async {
        final target = FilesPath.join(path, _validName(text));
        if (_entries.any((e) => e.path == target)) throw const FilesException(FilesErrorKind.exists);
        await api.write(target, '');
      });

  Future<bool> rename(FilesEntry entry, String text) async {
    if (text.trim() == entry.displayName) return true;
    return _perform(() async {
      final destination = FilesPath.join(FilesPath.dirname(entry.path), _validName(text));
      await api.move(entry.path, destination);
    });
  }

  /// 与 Web 面板一致：目标为目录，最终路径 = 目录 + 原文件名。
  Future<bool> move(List<FilesEntry> items, String directory) async {
    final dir = directory.trim();
    if (dir.isEmpty || items.isEmpty) return false;
    final ok = await _perform(() async {
      for (final entry in items) {
        final destination = FilesPath.join(dir, FilesPath.basename(entry.path));
        if (destination == entry.path) continue;
        await api.move(entry.path, destination);
      }
    });
    if (ok) _clearSelection();
    return ok;
  }

  Future<bool> copy(List<FilesEntry> items, String directory) async {
    final dir = directory.trim();
    if (dir.isEmpty || items.isEmpty) return false;
    final ok = await _perform(() async {
      for (final entry in items) {
        final destination = FilesPath.join(dir, FilesPath.basename(entry.path));
        if (destination == entry.path) throw const FilesException(FilesErrorKind.sameLocation);
        await api.copy(entry.path, destination);
      }
    });
    if (ok) _clearSelection();
    return ok;
  }

  Future<bool> delete(List<FilesEntry> items) async {
    if (items.isEmpty) return false;
    final ok = await _perform(() async {
      for (final entry in items) {
        await api.delete(entry.path);
      }
    });
    if (ok) _clearSelection();
    return ok;
  }

  static bool isValidMode(String text) {
    final mode = text.trim();
    return mode.length >= 3 && mode.length <= 4 && mode.split('').every('01234567'.contains);
  }

  Future<bool> chmod(List<FilesEntry> items, String text) async {
    final mode = text.trim();
    if (items.isEmpty) return false;
    final ok = await _perform(() async {
      if (!isValidMode(mode)) throw const FilesException(FilesErrorKind.invalidMode);
      for (final entry in items) {
        await api.chmod(entry.path, mode);
      }
    });
    if (ok) _clearSelection();
    return ok;
  }

  Future<bool> chown(List<FilesEntry> items, String ownerText, String groupText) async {
    final owner = ownerText.trim();
    final group = groupText.trim();
    if (items.isEmpty) return false;
    final ok = await _perform(() async {
      if (owner.isEmpty && group.isEmpty) throw const FilesException(FilesErrorKind.ownerRequired);
      for (final entry in items) {
        await api.chown(entry.path, owner, group);
      }
    });
    if (ok) _clearSelection();
    return ok;
  }

  void _clearSelection() {
    if (!selecting && selected.isEmpty) return;
    selecting = false;
    selected.clear();
    _notify();
  }

  // MARK: 传输

  bool get transferring => transfer != null;

  DateTime _lastProgress = DateTime.fromMillisecondsSinceEpoch(0);

  /// 进度回调很频繁（dio 每 1 KB 回调一次），限制界面刷新频率
  void _notifyProgress({bool force = false}) {
    final now = DateTime.now();
    if (!force && now.difference(_lastProgress) < const Duration(milliseconds: 150)) return;
    _lastProgress = now;
    _notify();
  }

  /// 依次下载到临时目录；全部完成后返回文件列表（取消或失败返回 null）。
  Future<List<File>?> download(List<FilesEntry> items) async {
    final files = items.where((e) => !e.isDirectory).toList();
    if (files.isEmpty) return null;
    if (transfer != null) {
      _report(const FilesException(FilesErrorKind.transferBusy));
      return null;
    }
    final token = CancelToken();
    _transferToken = token;
    final current = FilesTransfer(
      kind: FilesTransferKind.download,
      name: files.first.displayName,
      count: files.length,
      total: files.first.byteSize,
    );
    transfer = current;
    _notify();
    final result = <File>[];
    try {
      final folder = await FilesApi.prepareDownloadFolder();
      for (final (index, entry) in files.indexed) {
        current
          ..name = entry.displayName
          ..index = index + 1
          ..sent = 0
          ..total = entry.byteSize;
        _notify();
        result.add(await api.download(
          entry.path,
          entry.displayName,
          folder,
          cancelToken: token,
          onProgress: (received, total) {
            current
              ..sent = received
              ..total = total > 0 ? total : entry.byteSize;
            _notifyProgress(force: total > 0 && received >= total);
          },
        ));
      }
      if (files.length > 1) _clearSelection();
      return result;
    } catch (e) {
      _report(e);
      return null;
    } finally {
      transfer = null;
      _transferToken = null;
      _notify();
    }
  }

  /// 依次上传到当前目录
  Future<void> upload(List<FilesUploadSource> sources) async {
    if (sources.isEmpty || path.isEmpty) return;
    if (transfer != null) {
      _report(const FilesException(FilesErrorKind.transferBusy));
      return;
    }
    final directory = path;
    final token = CancelToken();
    _transferToken = token;
    final current = FilesTransfer(kind: FilesTransferKind.upload, name: sources.first.name, count: sources.length);
    transfer = current;
    _notify();
    try {
      for (final (index, source) in sources.indexed) {
        if (token.isCancelled) break;
        current
          ..name = source.name
          ..index = index + 1
          ..sent = 0
          ..total = source.size;
        _notify();
        try {
          await api.upload(
            source,
            FilesPath.join(directory, source.name),
            cancelToken: token,
            onProgress: (sent, total) {
              current
                ..sent = sent
                ..total = total;
              _notifyProgress(force: sent >= total);
            },
          );
        } catch (e) {
          if (!_isCancel(e)) _report(FilesUploadError(source.name, e));
          break;
        }
      }
    } finally {
      transfer = null;
      _transferToken = null;
      _notify();
    }
    if (path == directory) await load(directory);
  }

  void cancelTransfer() => _transferToken?.cancel();
}

/// 某个文件上传失败（界面显示“文件名：原因”）
class FilesUploadError implements Exception {
  const FilesUploadError(this.name, this.error);

  final String name;
  final Object error;

  @override
  String toString() => '$name：$error';
}
