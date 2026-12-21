import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

import '../models/instance.dart';
import '../models/node.dart';
import '../state/repository.dart';
import '../util/format.dart';

/// 与原生代码的通道：
/// - iOS：把面板列表和凭据同步给 WidgetKit 小组件（App Group + 共享钥匙串，格式与小组件的 InstanceStore 一致）
/// - Android：把当前面板摘要写给桌面小组件（home_widget）
abstract final class NativeBridge {
  static const _widget = MethodChannel('komari/widget');
  static const androidWidget = 'com.wugan666.komari.KomariWidgetProvider';

  static bool get _isIos => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  static bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> syncInstances(InstanceRepository repo) async {
    if (!_isIos) return;
    try {
      await _widget.invokeMethod('sync', {
        'instances': [for (final i in repo.instances) i.toJson()],
        'selected': repo.selectedId,
        'credentials': {for (final i in repo.instances) i.id: repo.credential(i.id)},
      });
    } catch (e) {
      debugPrint('widget sync: $e');
    }
  }

  static DateTime _lastSummary = DateTime.fromMillisecondsSinceEpoch(0);
  static String? _lastInstance;

  /// 前台每分钟最多写一次；后台轮询每次都写
  static Future<void> updateSummary(
    Instance instance,
    List<Node> nodes,
    Map<String, NodeStatus> status, {
    bool throttle = false,
  }) async {
    if (!_isAndroid) return;
    final now = DateTime.now();
    // Another panel's summary goes out at once, not a minute later.
    if (throttle && instance.id == _lastInstance && now.difference(_lastSummary).inSeconds < 60) return;
    _lastSummary = now;
    _lastInstance = instance.id;
    double up = 0, down = 0;
    var online = 0;
    for (final n in nodes) {
      final s = status[n.uuid];
      if (s?.online ?? false) online++;
      up += s?.netOut ?? 0;
      down += s?.netIn ?? 0;
    }
    final sorted = [...nodes]
      ..sort((a, b) {
        final ao = status[a.uuid]?.online ?? false;
        final bo = status[b.uuid]?.online ?? false;
        if (ao != bo) return ao ? 1 : -1; // 离线的排前面
        return a.weight.compareTo(b.weight);
      });
    final summary = {
      'title': instance.displayName,
      'online': online,
      'total': nodes.length,
      'up': Format.speed(up),
      'down': Format.speed(down),
      'updated': '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      'nodes': [
        for (final n in sorted.take(6))
          {
            'name': '${n.region} ${n.displayName}'.trim(),
            'online': status[n.uuid]?.online ?? false,
            'cpu': Format.percent(status[n.uuid]?.cpu, digits: 0),
            'ram': Format.ratio(status[n.uuid]?.ramFraction),
          },
      ],
    };
    await _write(jsonEncode(summary));
  }

  /// No panel left: the widget goes back to its empty state.
  static Future<void> clearSummary() async {
    if (!_isAndroid) return;
    _lastInstance = null;
    await _write(null);
  }

  static Future<void> _write(String? summary) async {
    try {
      await HomeWidget.saveWidgetData<String>('summary', summary);
      await HomeWidget.updateWidget(qualifiedAndroidName: androidWidget);
    } catch (e) {
      debugPrint('widget update: $e');
    }
  }
}
