import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/navigation.dart';
import '../features/node_detail/node_detail_page.dart';
import '../state/instances.dart';

/// 通知点击 / 小组件 / `komari://node/<uuid>` 链接跳到节点详情
abstract final class DeepLinks {
  static ProviderContainer? _container;
  static String? _pending;

  static void attach(ProviderContainer container) {
    _container = container;
    final pending = _pending;
    _pending = null;
    if (pending != null) handlePayload(pending);
  }

  /// 通知负载：`node|<instanceId>|<uuid>`
  static String nodePayload(String instanceId, String uuid) => 'node|$instanceId|$uuid';

  static void handlePayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    final container = _container;
    if (container == null) {
      _pending = payload;
      return;
    }
    final parts = payload.split('|');
    if (parts.length == 3 && parts[0] == 'node') {
      unawaited(openNode(parts[2], instanceId: parts[1]));
    }
  }

  /// `komari://node/<uuid>`
  static void handleUri(Uri? uri) {
    if (uri == null || uri.scheme != 'komari') return;
    if (uri.host == 'node' && uri.pathSegments.isNotEmpty) handlePayload(nodePayload('', uri.pathSegments.first));
  }

  static Future<void> openNode(String uuid, {String? instanceId}) async {
    final container = _container;
    if (container == null || uuid.isEmpty) return;
    final notifier = container.read(instancesProvider.notifier);
    final state = container.read(instancesProvider);
    if (instanceId != null &&
        instanceId.isNotEmpty &&
        instanceId != state.selectedId &&
        state.list.any((i) => i.id == instanceId)) {
      await notifier.select(instanceId);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    for (var i = 0; i < 20; i++) {
      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted) {
        unawaited(pushPage(context, NodeDetailPage(uuid: uuid)));
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }
}
