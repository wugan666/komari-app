import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 安卓后台运行权限：电池优化白名单，以及小米、华为、OPPO、vivo 等系统的自启动管理页。
/// 后台轮询（通知）靠 WorkManager，被电池优化或厂商的后台管理限制时会延迟甚至不运行。
abstract final class BackgroundRunning {
  static const _channel = MethodChannel('komari/background');

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// 是否已不受电池优化限制；不支持或查询失败时当作已允许，免得反复打扰
  static Future<bool> isUnrestricted() async {
    if (!supported) return true;
    try {
      return await _channel.invokeMethod<bool>('isIgnoringBatteryOptimizations') ?? true;
    } catch (_) {
      return true;
    }
  }

  /// 弹出系统的“允许在后台运行”对话框；不支持时打开电池优化列表
  static Future<void> requestUnrestricted() async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<bool>('requestIgnoreBatteryOptimizations');
    } catch (_) {}
  }

  /// 打开本应用的系统通知设置（权限被拒过后，系统不再弹申请框）
  static Future<void> openNotificationSettings() async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<bool>('openNotificationSettings');
    } catch (_) {}
  }

  /// 打开厂商的自启动 / 后台管理页，找不到时打开本应用的系统设置
  static Future<void> openAutostartSettings() async {
    if (!supported) return;
    try {
      await _channel.invokeMethod<bool>('openAutostartSettings');
    } catch (_) {}
  }
}
