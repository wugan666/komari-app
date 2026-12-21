import 'dart:convert';

import '../models/node.dart';

enum AlertKind { offline, online, expiry, traffic }

class NodeAlert {
  const NodeAlert({required this.kind, required this.key, required this.node, this.value = 0});

  final AlertKind kind;

  /// 去重键；同一个键只通知一次
  final String key;
  final Node node;

  /// expiry：剩余天数；traffic：已用百分比
  final int value;
}

/// 一个面板上次轮询的快照：各节点在线状态 + 已发送过的提醒键
class PollSnapshot {
  PollSnapshot({Map<String, bool>? online, Set<String>? sent}) : online = online ?? {}, sent = sent ?? {};

  final Map<String, bool> online;
  final Set<String> sent;

  bool get isEmpty => online.isEmpty;

  String encode() => jsonEncode({'online': online, 'sent': sent.toList()});

  static PollSnapshot decode(String? raw) {
    if (raw == null) return PollSnapshot();
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return PollSnapshot(
        online: (json['online'] as Map? ?? {}).map((k, v) => MapEntry(k.toString(), v == true)),
        sent: (json['sent'] as List? ?? []).map((e) => e.toString()).toSet(),
      );
    } catch (_) {
      return PollSnapshot();
    }
  }
}

/// 对比上次快照，算出要发的提醒和新快照。第一次轮询（没有快照）不发离线/上线提醒。
(List<NodeAlert>, PollSnapshot) computeAlerts({
  required PollSnapshot previous,
  required List<Node> nodes,
  required Map<String, NodeStatus> status,
  required bool offline,
  required bool expiry,
  required bool traffic,
  DateTime? now,
}) {
  final alerts = <NodeAlert>[];
  final next = PollSnapshot();
  final first = previous.isEmpty;
  final current = now ?? DateTime.now();
  final uuids = nodes.map((n) => n.uuid).toSet();
  // 只保留仍存在的节点的去重键
  for (final key in previous.sent) {
    final parts = key.split(':');
    if (parts.length >= 2 && uuids.contains(parts[1])) next.sent.add(key);
  }

  for (final node in nodes) {
    final s = status[node.uuid];
    final isOnline = s?.online ?? false;
    next.online[node.uuid] = isOnline;
    final was = previous.online[node.uuid];
    if (offline && !first && was != null && was != isOnline) {
      alerts.add(
        NodeAlert(kind: isOnline ? AlertKind.online : AlertKind.offline, key: 'state:${node.uuid}', node: node),
      );
    }

    final expiredAt = node.expiredAt;
    if (expiredAt != null) {
      final hoursLeft = expiredAt.difference(current).inHours;
      final stamp = expiredAt.toUtc().toIso8601String().substring(0, 10);
      if (hoursLeft >= 0 && hoursLeft <= 24 * 3) {
        final threshold = hoursLeft <= 24 ? 1 : 3;
        final key = 'expiry$threshold:${node.uuid}:$stamp';
        if (!next.sent.contains(key)) {
          next.sent.add(key);
          if (expiry) {
            alerts.add(
              NodeAlert(kind: AlertKind.expiry, key: key, node: node, value: (hoursLeft / 24).ceil().clamp(0, 3)),
            );
          }
        }
      }
    }

    final limit = node.trafficLimit ?? 0;
    if (limit > 0 && s != null) {
      final ratio = s.trafficUsed(node.trafficLimitType) / limit;
      if (ratio < 0.9) {
        next.sent.removeWhere((k) => k.startsWith('traffic') && k.split(':')[1] == node.uuid);
      } else {
        final threshold = ratio >= 1 ? 100 : 90;
        final key = 'traffic$threshold:${node.uuid}';
        if (!next.sent.contains(key)) {
          next.sent.add(key);
          if (threshold == 100) next.sent.add('traffic90:${node.uuid}');
          if (traffic) {
            alerts.add(NodeAlert(kind: AlertKind.traffic, key: key, node: node, value: (ratio * 100).floor()));
          }
        }
      }
    }
  }
  return (alerts, next);
}
