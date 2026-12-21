import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/komari_client.dart';
import '../api/komari_exception.dart';
import '../models/node.dart';
import 'instances.dart';

class NodesState {
  const NodesState({
    this.nodes = const [],
    this.status = const {},
    this.loading = true,
    this.error,
    this.updatedAt,
    this.authLost = false,
  });

  final List<Node> nodes;
  final Map<String, NodeStatus> status;
  final bool loading;
  final String? error;
  final DateTime? updatedAt;

  /// The last refresh failed because the panel no longer knows this login.
  final bool authLost;

  /// Refreshing fails and what shows is from [updatedAt]; a single miss on a
  /// flaky network doesn't count.
  bool get isStale {
    if (error == null || nodes.isEmpty) return false;
    final at = updatedAt;
    return authLost || at == null || DateTime.now().difference(at) >= const Duration(seconds: 10);
  }

  // Looked up by every card on every refresh, so built once per state.
  static final _byUuid = Expando<Map<String, Node>>();
  static final _groups = Expando<List<String>>();

  Node? node(String uuid) => (_byUuid[this] ??= {for (final n in nodes) n.uuid: n})[uuid];
  NodeStatus? statusOf(String uuid) => status[uuid];
  bool isOnline(String uuid) => status[uuid]?.online ?? false;

  List<String> get groups =>
      _groups[this] ??= nodes.map((n) => n.group).where((g) => g.isNotEmpty).toSet().toList()..sort();
  int get onlineCount => nodes.where((n) => isOnline(n.uuid)).length;
  double get totalUpload => nodes.fold(0, (sum, n) => sum + (status[n.uuid]?.netOut ?? 0));
  double get totalDownload => nodes.fold(0, (sum, n) => sum + (status[n.uuid]?.netIn ?? 0));
  double get totalTrafficUp => nodes.fold(0, (sum, n) => sum + (status[n.uuid]?.netTotalUp ?? 0));
  double get totalTrafficDown => nodes.fold(0, (sum, n) => sum + (status[n.uuid]?.netTotalDown ?? 0));

  NodesState copyWith({
    List<Node>? nodes,
    Map<String, NodeStatus>? status,
    bool? loading,
    String? error,
    bool clearError = false,
    DateTime? updatedAt,
    bool? authLost,
  }) => NodesState(
    nodes: nodes ?? this.nodes,
    status: status ?? this.status,
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
    updatedAt: updatedAt ?? this.updatedAt,
    authLost: clearError ? false : (authLost ?? this.authLost),
  );
}

/// 当前实例的节点与实时状态：前台且有页面在看时每 2 秒刷新状态，每分钟刷新节点信息。
/// 切到后台，或者看它的页面都不可见（终端、文件、设置等页面盖住时）就停下。
final nodesProvider = NotifierProvider<NodesNotifier, NodesState>(NodesNotifier.new);

class NodesNotifier extends Notifier<NodesState> {
  Timer? _timer;
  AppLifecycleListener? _lifecycle;
  KomariClient? _client;
  DateTime _nodesFetchedAt = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _sessionCheckedAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// The client whose refresh is under way. The notifier outlives a switch
  /// of panel, so a request to the old one (a dead host waits out its
  /// timeouts) must not hold back the new one's.
  KomariClient? _inFlight;
  bool _foreground = true;
  bool _watched = true;

  @override
  NodesState build() {
    final client = ref.watch(clientProvider);
    _client = client;
    _inFlight = null;
    _nodesFetchedAt = DateTime.fromMillisecondsSinceEpoch(0);
    _sessionCheckedAt = DateTime.fromMillisecondsSinceEpoch(0);
    ref.onDispose(_dispose);
    if (client == null) return const NodesState(loading: false);
    _foreground = true;
    _watched = true;
    _lifecycle = AppLifecycleListener(
      onResume: () => _setForeground(true),
      onHide: () => _setForeground(false),
      onPause: () => _setForeground(false),
    );
    // Every listener paused (a hidden tab, a covered route) or gone.
    ref.onCancel(() {
      _watched = false;
      _sync();
    });
    ref.onResume(() {
      _watched = true;
      _sync();
    });
    _start();
    return const NodesState();
  }

  void _setForeground(bool value) {
    _foreground = value;
    _sync();
  }

  void _sync() {
    if (_client == null) return;
    if (_foreground && _watched) {
      if (_timer == null) _start();
    } else {
      _stop();
    }
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => refresh());
    scheduleMicrotask(refresh);
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> refresh({bool forceNodes = false}) async {
    final client = _client;
    if (client == null || identical(_inFlight, client)) return;
    _inFlight = client;
    try {
      await _checkSession(client);
      var nodes = state.nodes;
      if (forceNodes || nodes.isEmpty || DateTime.now().difference(_nodesFetchedAt).inSeconds > 60) {
        nodes = await client.nodes();
        _nodesFetchedAt = DateTime.now();
      }
      final status = await client.latestStatus();
      if (!identical(client, _client)) return;
      state = state.copyWith(nodes: nodes, status: status, loading: false, clearError: true, updatedAt: DateTime.now());
    } on KomariException catch (e) {
      if (!identical(client, _client)) return;
      var lost = e.isUnauthorized;
      // A guest is refused what a login may do (or the whole private site).
      if (!lost && (e.isPermissionDenied || e.message.contains('Private site'))) lost = await client.sessionLost();
      if (!identical(client, _client)) return;
      state = state.copyWith(loading: false, error: e.toString(), authLost: lost);
      if (lost) unawaited(ref.read(instancesProvider.notifier).handleUnauthorized());
    } catch (e) {
      if (!identical(client, _client)) return;
      state = state.copyWith(loading: false, error: e.toString(), authLost: false);
    } finally {
      if (identical(_inFlight, client)) _inFlight = null;
    }
  }

  /// Checks a login panel's session on the first refresh and every five
  /// minutes after: an ended one gets no 401 here, only the guest view.
  Future<void> _checkSession(KomariClient client) async {
    if (!client.isAdmin || DateTime.now().difference(_sessionCheckedAt) < const Duration(minutes: 5)) return;
    if (await client.sessionLost()) throw const KomariException.unauthorized();
    _sessionCheckedAt = DateTime.now();
  }

  void _dispose() {
    _stop();
    _lifecycle?.dispose();
    _lifecycle = null;
  }
}
