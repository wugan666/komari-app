import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../api/komari_client.dart';
import '../api/komari_exception.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/instance.dart';
import '../models/node.dart';
import '../state/notify_settings.dart';
import '../state/repository.dart';
import '../state/settings.dart';
import 'alerts.dart';
import 'deeplink.dart';
import 'native_bridge.dart';

const _taskName = 'komari.poll';
const _channelId = 'komari_alerts';

@pragma('vm:entry-point')
void backgroundDispatcher() {
  Workmanager().executeTask((task, input) async {
    try {
      await BackgroundService.poll();
    } catch (e) {
      debugPrint('komari poll failed: $e');
    }
    return true;
  });
}

/// 安卓后台轮询：workmanager 每 15 分钟检查一次开启通知的面板，发本地通知并刷新桌面小组件。
abstract final class BackgroundService {
  static final _notifications = FlutterLocalNotificationsPlugin();
  static bool _notificationsReady = false;

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> _initNotifications() async {
    if (_notificationsReady) return;
    _notificationsReady = true;
    await _notifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) => DeepLinks.handlePayload(response.payload),
    );
  }

  /// App 启动时调用
  static Future<void> init(InstanceRepository repo) async {
    if (!supported) return;
    await _initNotifications();
    // Alerts are on for a new panel by default, but Android 13+ drops them
    // until the app may post: ask once at launch, not on every one.
    if (repo.instances.any((i) => i.notify) && !(repo.prefs.getBool(_askedKey) ?? false)) {
      await repo.prefs.setBool(_askedKey, true);
      await ensurePermission();
    }
    final launch = await _notifications.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      DeepLinks.handlePayload(launch?.notificationResponse?.payload);
    }
    await Workmanager().initialize(backgroundDispatcher);
    await Workmanager().registerPeriodicTask(
      _taskName,
      _taskName,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  }

  static const _askedKey = 'notify.permissionAsked';

  /// Whether Android lets the app post notifications; null where unknown.
  static Future<bool?> notificationsEnabled() async {
    if (!supported) return null;
    try {
      await _initNotifications();
      return await _notifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.areNotificationsEnabled();
    } catch (_) {
      return null;
    }
  }

  /// Asks for the permission unless it is already granted.
  static Future<void> ensurePermission() async {
    if (!supported || (await notificationsEnabled() ?? true)) return;
    await requestPermission();
  }

  static Future<void> requestPermission() async {
    if (!supported) return;
    await _initNotifications();
    await _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  static Future<void> runNow() async {
    if (!supported) return;
    await Workmanager().registerOneOffTask(
      '$_taskName.now',
      _taskName,
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingWorkPolicy.replace,
    );
  }

  static AppLocalizations _l10n(SharedPreferences prefs) {
    final settings = AppSettings.fromJsonString(prefs.getString(SettingsKeys.settings));
    final locale = settings.localeValue ?? PlatformDispatcher.instance.locale;
    try {
      return lookupAppLocalizations(locale);
    } catch (_) {
      return lookupAppLocalizations(const Locale('en'));
    }
  }

  /// 后台任务本体；也可以在前台调用
  static Future<void> poll() async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final repo = await InstanceRepository.load(prefs: prefs);
    final types = NotifyTypes.read(prefs);
    final l10n = _l10n(prefs);
    await _initNotifications();

    for (final instance in repo.instances) {
      final isSelected = instance.id == repo.selectedId;
      if (!instance.notify && !isSelected) continue;
      try {
        final client = KomariClient(instance: instance, credential: repo.credential(instance.id));
        List<Node> nodes;
        Map<String, NodeStatus> status;
        try {
          (nodes, status) = await _fetch(client);
        } on KomariException catch (e) {
          if (!e.isUnauthorized) rethrow;
          final relogged = await _relogin(repo, instance);
          if (relogged == null) rethrow;
          (nodes, status) = await _fetch(relogged);
        }
        if (isSelected) await NativeBridge.updateSummary(instance, nodes, status);
        if (!instance.notify) continue;
        final key = 'poller.${instance.id}';
        final previous = PollSnapshot.decode(prefs.getString(key));
        final (alerts, next) = computeAlerts(
          previous: previous,
          nodes: nodes,
          status: status,
          offline: types.offline,
          expiry: types.expiry,
          traffic: types.traffic,
        );
        await prefs.setString(key, next.encode());
        for (final alert in alerts) {
          await _show(l10n, instance, alert);
        }
      } catch (e) {
        debugPrint('komari poll ${instance.displayName}: $e');
      }
    }
  }

  static Future<(List<Node>, Map<String, NodeStatus>)> _fetch(KomariClient client) async {
    // An ended session gets the guest view, not a 401: alerts from that would
    // be about the wrong nodes.
    if (await client.sessionLost()) throw const KomariException.unauthorized();
    return (await client.nodes(), await client.latestStatus());
  }

  static Future<KomariClient?> _relogin(InstanceRepository repo, Instance instance) async {
    final password = repo.password(instance.id);
    final base = KomariClient.normalizeBaseUrl(instance.baseUrl);
    if (instance.authMode != AuthMode.password || password == null || base == null) return null;
    final token = await KomariClient.login(baseUri: base, username: instance.username, password: password);
    await repo.setCredential(instance.id, token);
    return KomariClient(instance: instance, credential: token);
  }

  static Future<void> _show(AppLocalizations l10n, Instance instance, NodeAlert alert) async {
    final name = alert.node.displayName;
    final title = switch (alert.kind) {
      AlertKind.offline => l10n.alertOffline(name),
      AlertKind.online => l10n.alertOnline(name),
      AlertKind.expiry => l10n.alertExpiry(name, alert.value),
      AlertKind.traffic => l10n.alertTraffic(name, alert.value),
    };
    await _notifications.show(
      id: '${instance.id}/${alert.key}'.hashCode & 0x7fffffff,
      title: title,
      body: instance.displayName,
      payload: DeepLinks.nodePayload(instance.id, alert.node.uuid),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          l10n.alertChannel,
          channelDescription: l10n.alertChannelDescription,
          importance: Importance.high,
          priority: Priority.high,
          groupKey: instance.id,
          // Node names stay off a locked screen.
          visibility: NotificationVisibility.private,
        ),
      ),
    );
  }
}
