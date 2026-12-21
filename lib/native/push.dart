import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../api/komari_client.dart';
import '../models/instance.dart';
import '../state/repository.dart';
import '../util/json.dart';
import 'deeplink.dart';

/// iOS APNs：原生 AppDelegate 申请权限、拿到 token 后经 komari/push 通道交给 Dart，
/// Dart 调 admin:registerPushDevice 登记到每个管理员面板。通知点击回传 client_uuid。
abstract final class PushService {
  static const _channel = MethodChannel('komari/push');
  static String? _token;
  static String _environment = 'production';
  static String _bundleId = 'com.wugan666.komari';
  static String _deviceName = 'iPhone';
  static InstanceRepository? _repo;

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static Future<void> init(InstanceRepository repo) async {
    if (!supported) return;
    _repo = repo;
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'token':
          _readInfo(call.arguments);
          await _registerAll();
        case 'tap':
          final uuid = asString(asMap(call.arguments)['client_uuid']);
          if (uuid != null && uuid.isNotEmpty) unawaited(_open(uuid));
      }
      return null;
    });
    try {
      _readInfo(await _channel.invokeMethod('state'));
      final pending = asString(asMap(await _channel.invokeMethod('takeLaunchTap'))['client_uuid']);
      if (pending != null && pending.isNotEmpty) unawaited(_open(pending));
    } catch (_) {}
    if (repo.instances.any((i) => i.isAdmin)) unawaited(_requestAuthorization());
  }

  /// An alert carries only the node's uuid: with several admin panels, find
  /// whose it is (the selected one first) before opening it.
  static Future<void> _open(String uuid) async {
    String? owner;
    final repo = _repo;
    final admins = [...?repo?.instances.where((i) => i.isAdmin)];
    if (repo != null && admins.length > 1) {
      admins.sort((a, b) => (a.id == repo.selectedId ? 0 : 1).compareTo(b.id == repo.selectedId ? 0 : 1));
      for (final instance in admins) {
        try {
          final client = KomariClient(instance: instance, credential: repo.credential(instance.id));
          final nodes = await client.nodes().timeout(const Duration(seconds: 6));
          if (nodes.any((n) => n.uuid == uuid)) {
            owner = instance.id;
            break;
          }
        } catch (_) {}
      }
    }
    await DeepLinks.openNode(uuid, instanceId: owner);
  }

  static void _readInfo(Object? args) {
    final map = asMap(args);
    final token = asString(map['token']);
    if (token != null && token.isNotEmpty) _token = token;
    _environment = asString(map['environment']) ?? _environment;
    _bundleId = asString(map['bundle_id']) ?? _bundleId;
    _deviceName = asString(map['name']) ?? _deviceName;
  }

  static Future<bool> _requestAuthorization() async {
    try {
      return await _channel.invokeMethod<bool>('requestAuthorization') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _registerAll() async {
    final repo = _repo;
    if (repo == null || _token == null) return;
    for (final instance in repo.instances.where((i) => i.isAdmin)) {
      final credential = repo.credential(instance.id);
      if (credential == null) continue;
      try {
        await register(KomariClient(instance: instance, credential: credential));
      } catch (_) {}
    }
  }

  /// 登记本机到某个面板；没有 token（未签名构建或未授权）返回 false
  static Future<bool> register(KomariClient client) async {
    if (!supported) return false;
    if (_token == null) {
      await _requestAuthorization();
      for (var i = 0; i < 20 && _token == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    }
    final token = _token;
    if (token == null) return false;
    await client.call('admin:registerPushDevice', {
      'token': token,
      'name': _deviceName,
      'environment': _environment,
      'bundle_id': _bundleId,
    });
    return true;
  }

  /// 发送测试推送，返回（成功数，失败数）
  static Future<(int, int)> test(KomariClient client) async {
    final result = asList(await client.call('admin:testPush', {if (_token != null) 'token': _token}));
    var ok = 0;
    for (final item in result) {
      if (asInt(asMap(item)['status']) == 200) ok++;
    }
    return (ok, result.length - ok);
  }

  static Future<void> onAdminSignedIn(Instance instance, KomariClient client) async {
    if (!supported) return;
    if (await _requestAuthorization()) {
      try {
        await register(client);
      } catch (_) {}
    }
  }

  static Future<void> unregister(KomariClient client) async {
    final token = _token;
    if (!supported || token == null || !client.isAdmin) return;
    try {
      await client.call('admin:unregisterPushDevice', {'token': token});
    } catch (_) {}
  }
}
