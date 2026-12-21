import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/komari_client.dart';
import '../api/komari_exception.dart';
import '../models/node.dart';
import 'instances.dart';

class NodesState {
  const NodesState({this.nodes = const [], this.status = const {}, this.loading = true, this.error, this.updatedAt});

  final List<Node> nodes;
  final Map<String, NodeStatus> status;
  final bool loading;
  final String? error;
  final DateTime? updatedAt;

  Node? node(String uuid) => nodes.where((n) => n.uuid == uuid).firstOrNull;
  NodeStatus? statusOf(String uuid) => status[uuid];
  bool isOnline(String uuid) => status[uuid]?.online ?? false;

  List<String> get groups => nodes.map((n) => n.group).where((g) => g.isNotEmpty).toSet().toList()..sort();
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
  }) => NodesState(
    nodes: nodes ?? this.nodes,
    status: status ?? this.status,
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

/// 当前实例的节点与实时状态：前台时每 2 秒刷新状态，每分钟刷新节点信息。
final nodesProvider = NotifierProvider<NodesNotifier, NodesState>(NodesNotifier.new);

class NodesNotifier extends Notifier<NodesState> {
  Timer? _timer;
  AppLifecycleListener? _lifecycle;
  KomariClient? _client;
  DateTime _nodesFetchedAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _inFlight = false;

  @override
  NodesState build() {
    final client = ref.watch(clientProvider);
    _client = client;
    _nodesFetchedAt = DateTime.fromMillisecondsSinceEpoch(0);
    ref.onDispose(_dispose);
    if (client == null) return const NodesState(loading: false);
    _lifecycle = AppLifecycleListener(onResume: _start, onHide: _stop, onPause: _stop);
    _start();
    return const NodesState();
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
    if (client == null || _inFlight) return;
    _inFlight = true;
    try {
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
      state = state.copyWith(loading: false, error: e.toString());
      if (e.isUnauthorized) unawaited(ref.read(instancesProvider.notifier).handleUnauthorized());
    } catch (e) {
      if (!identical(client, _client)) return;
      state = state.copyWith(loading: false, error: e.toString());
    } finally {
      _inFlight = false;
    }
  }

  void _dispose() {
    _stop();
    _lifecycle?.dispose();
    _lifecycle = null;
  }
}
