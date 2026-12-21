import '../../api/komari_client.dart';
import '../../models/node.dart';
import '../../util/dates.dart';
import '../../util/json.dart';

/// Typed wrappers for the panel-wide admin RPCs (web/rpc/jsonrpc on the controller):
/// offline alerts, notification settings, APNs devices, login sessions and the audit log.
class PanelApi {
  const PanelApi(this.client);

  final KomariClient client;

  // MARK: Offline alerts (admin.notification.go)

  /// admin:listClients, in the panel's order (weight, then as returned).
  Future<List<Node>> listClients() async {
    final list = asList(await client.call('admin:listClients')).map((e) => Node(Map.of(asMap(e)))).toList();
    final indexed = list.indexed.toList()
      ..sort((a, b) {
        final w = a.$2.weight.compareTo(b.$2.weight);
        return w != 0 ? w : a.$1.compareTo(b.$1);
      });
    return [for (final e in indexed) e.$2];
  }

  /// admin:listOfflineNotifications; nodes without a row have alerts off.
  Future<Map<String, OfflineAlert>> listOfflineAlerts() async {
    final list = asList(await client.call('admin:listOfflineNotifications'));
    return {for (final alert in list.map((e) => OfflineAlert.fromJson(asMap(e)))) alert.client: alert};
  }

  /// admin:editOfflineNotification upserts enable and grace_period. The handler also takes a raw
  /// array, but call() sends an object, so the list goes under "notifications".
  Future<void> editOfflineAlerts(List<OfflineAlert> alerts) async {
    if (alerts.isEmpty) return;
    await client.call('admin:editOfflineNotification', {
      'notifications': [for (final a in alerts) a.toJson()],
    });
  }

  /// admin:enableOfflineNotification / admin:disableOfflineNotification with { uuids }; a new row
  /// gets the controller's default grace period (180 s).
  Future<void> setOfflineAlertsEnabled(List<String> uuids, bool enable) async {
    if (uuids.isEmpty) return;
    await client.call(enable ? 'admin:enableOfflineNotification' : 'admin:disableOfflineNotification', {
      'uuids': uuids,
    });
  }

  // MARK: Settings (admin.misc.go, admin.system.go)

  Future<PanelSettings> getSettings() async => PanelSettings(Map.of(asMap(await client.call('admin:getSettings'))));

  /// admin:editSettings with only the keys whose value differs from [current]; nothing changed
  /// sends nothing. Returns the keys sent.
  Future<Map<String, dynamic>> editSettings(Map<String, dynamic> changes, {Map<String, dynamic>? current}) async {
    final sent = current == null ? Map<String, dynamic>.of(changes) : changedSettings(current, changes);
    if (sent.isEmpty) return sent;
    await client.call('admin:editSettings', sent);
    return sent;
  }

  /// admin:testSendMessage: one "Test" event through the configured channel.
  Future<void> testSendMessage() => client.call('admin:testSendMessage');

  // MARK: APNs devices (admin.push.go)

  /// admin:getPushSettings; the private key never comes back.
  Future<PushSettings> getPushSettings() async => PushSettings(asMap(await client.call('admin:getPushSettings')));

  /// admin:listPushDevices, most recently seen first.
  Future<List<PushDevice>> listPushDevices() async =>
      asList(await client.call('admin:listPushDevices')).map((e) => PushDevice(asMap(e))).toList();

  /// admin:unregisterPushDevice { token }; false when no such device.
  Future<bool> unregisterPushDevice(String token) async =>
      asBool(asMap(await client.call('admin:unregisterPushDevice', {'token': token}))['removed']) ?? false;

  /// admin:testPush, to one device or (no token) to all of them.
  Future<List<PushResult>> testPush({String? token}) async {
    final result = await client.call('admin:testPush', {if (token != null && token.isNotEmpty) 'token': token});
    return asList(result).map((e) => PushResult(asMap(e))).toList();
  }

  // MARK: Sessions (admin.misc.go, database/accounts/sessions.go)

  Future<SessionList> getSessions() async {
    final map = asMap(await client.call('admin:getSessions'));
    return SessionList(
      current: asString(map['current']) ?? '',
      sessions: asList(map['data']).map((e) => PanelSession(asMap(e))).toList(),
    );
  }

  /// admin:deleteSession { session } with the public ID from admin:getSessions.
  Future<void> deleteSession(String session) => client.call('admin:deleteSession', {'session': session});

  /// admin:deleteAllSessions removes every session of every user, the caller's own included.
  Future<void> deleteAllSessions() => client.call('admin:deleteAllSessions');

  // MARK: Audit log (admin.system.go)

  /// admin:getLogs, newest first. The handler binds limit and page as strings: numbers would be
  /// dropped and fall back to page 1 of 100.
  Future<AuditLogResult> getLogs({int page = 1, int limit = 50, String type = '', String query = ''}) async {
    final map = asMap(
      await client.call('admin:getLogs', {
        'limit': '$limit',
        'page': '$page',
        if (type.isNotEmpty) 'msg_type': type,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      }),
    );
    return AuditLogResult(
      logs: asList(map['logs']).map((e) => AuditLog(asMap(e))).toList(),
      total: asInt(map['total']) ?? 0,
    );
  }
}

/// The entries of [next] that differ from [current] (80 and 80.0 count as equal).
Map<String, dynamic> changedSettings(Map<String, dynamic> current, Map<String, dynamic> next) => {
  for (final e in next.entries)
    if (!current.containsKey(e.key) || current[e.key] != e.value) e.key: e.value,
};

/// What a data-masking API key reads in place of secrets and session IDs.
const redactedValue = '[REDACTED]';

bool isRedacted(String value) => value == redactedValue;

/// models.OfflineNotification
class OfflineAlert {
  const OfflineAlert({required this.client, this.enable = false, this.gracePeriod = defaultGrace, this.lastNotified});

  factory OfflineAlert.fromJson(Map<String, dynamic> json) => OfflineAlert(
    client: asString(json['client']) ?? '',
    enable: asBool(json['enable']) ?? false,
    gracePeriod: asInt(json['grace_period']) ?? defaultGrace,
    lastNotified: parseKomariDate(json['last_notified']),
  );

  /// The column default, which enable and the notifier use for a new row.
  static const defaultGrace = 180;

  final String client;
  final bool enable;

  /// Seconds a node stays offline before the alert goes out.
  final int gracePeriod;
  final DateTime? lastNotified;

  OfflineAlert copyWith({bool? enable, int? gracePeriod}) => OfflineAlert(
    client: client,
    enable: enable ?? this.enable,
    gracePeriod: gracePeriod ?? this.gracePeriod,
    lastNotified: lastNotified,
  );

  Map<String, dynamic> toJson() => {'client': client, 'enable': enable, 'grace_period': gracePeriod};
}

/// internal/config/settings.go, the keys the notification pages edit.
class PanelSettings {
  PanelSettings(this.json);

  final Map<String, dynamic> json;

  static const notificationEnabledKey = 'notification_enabled';
  static const notificationMethodKey = 'notification_method';
  static const expireEnabledKey = 'expire_notification_enabled';
  static const expireLeadDaysKey = 'expire_notification_lead_days';
  static const loginNotificationKey = 'login_notification';
  static const trafficLimitPercentageKey = 'traffic_limit_percentage';

  bool get notificationEnabled => asBool(json[notificationEnabledKey]) ?? true;
  String get notificationMethod => asString(json[notificationMethodKey]) ?? 'none';
  bool get expireEnabled => asBool(json[expireEnabledKey]) ?? true;
  int get expireLeadDays => asInt(json[expireLeadDaysKey]) ?? 7;
  bool get loginNotification => asBool(json[loginNotificationKey]) ?? true;
  double get trafficLimitPercentage => asDouble(json[trafficLimitPercentageKey]) ?? 80;

  PanelSettings merged(Map<String, dynamic> changes) => PanelSettings({...json, ...changes});
}

/// admin:getPushSettings
class PushSettings {
  PushSettings(this.json);

  final Map<String, dynamic> json;

  bool get enabled => asBool(json['enabled']) ?? false;
  bool get hasPrivateKey => asBool(json['has_private_key']) ?? false;
  int get deviceCount => asInt(json['device_count']) ?? 0;
}

/// models.PushDevice
class PushDevice {
  PushDevice(this.json);

  final Map<String, dynamic> json;

  String get token => asString(json['token']) ?? '';
  String get name => asString(json['name']) ?? '';
  String get environment => asString(json['environment']) ?? 'production';
  String get bundleId => asString(json['bundle_id']) ?? '';
  DateTime? get createdAt => parseKomariDate(json['created_at']);
  DateTime? get lastSeenAt => parseKomariDate(json['last_seen_at']);

  bool get isDevelopment => environment == 'development';

  /// A masked token can be neither tested nor removed.
  bool get actionable => token.isNotEmpty && !isRedacted(token);

  String get shortToken => token.length > 16 ? '${token.substring(0, 8)}…${token.substring(token.length - 8)}' : token;
}

/// push.Result; the token comes back masked.
class PushResult {
  PushResult(this.json);

  final Map<String, dynamic> json;

  String get token => asString(json['token']) ?? '';
  String get name => asString(json['name']) ?? '';
  int get status => asInt(json['status']) ?? 0;
  String get reason => asString(json['reason']) ?? '';
  bool get removed => asBool(json['removed']) ?? false;
  bool get ok => status == 200;
}

class SessionList {
  const SessionList({required this.current, required this.sessions});

  /// Public ID of the caller's session; empty for an API key.
  final String current;
  final List<PanelSession> sessions;

  bool isCurrent(PanelSession s) => current.isNotEmpty && !isRedacted(current) && s.id == current;
}

/// accounts.SessionInfo
class PanelSession {
  PanelSession(this.json);

  final Map<String, dynamic> json;

  /// Public opaque ID ("sess_…"); both "session" and "id" carry it.
  String get id => asString(json['session']) ?? asString(json['id']) ?? '';
  String get userUuid => asString(json['uuid']) ?? '';
  String get userAgent => asString(json['user_agent']) ?? '';
  String get ip => asString(json['ip']) ?? '';
  String get loginMethod => asString(json['login_method']) ?? '';
  String get latestUserAgent => asString(json['latest_user_agent']) ?? '';
  String get latestIp => asString(json['latest_ip']) ?? '';
  DateTime? get latestOnline => parseKomariDate(json['latest_online']);
  DateTime? get expires => parseKomariDate(json['expires']);
  DateTime? get createdAt => parseKomariDate(json['created_at']);

  bool get deletable => id.isNotEmpty && !isRedacted(id);

  /// The most recent user agent, else the one it signed in with.
  String get displayUserAgent => latestUserAgent.isNotEmpty ? latestUserAgent : userAgent;
  String get displayIp => latestIp.isNotEmpty ? latestIp : ip;
}

/// models.Log
class AuditLog {
  AuditLog(this.json);

  final Map<String, dynamic> json;

  int get id => asInt(json['id']) ?? 0;
  String get ip => asString(json['ip']) ?? '';
  String get uuid => asString(json['uuid']) ?? '';
  String get message => asString(json['message']) ?? '';
  String get type => asString(json['msg_type']) ?? '';
  DateTime? get time => parseKomariDate(json['time']);
}

class AuditLogResult {
  const AuditLogResult({required this.logs, required this.total});

  final List<AuditLog> logs;
  final int total;
}

/// A short label for a user agent: "Komari App", "Chrome · Windows", "curl".
String? userAgentLabel(String userAgent) {
  final ua = userAgent.toLowerCase();
  if (ua.trim().isEmpty) return null;
  if (ua.startsWith('komari-app')) return 'Komari App';
  for (final (key, name) in const [
    ('curl/', 'curl'),
    ('wget/', 'Wget'),
    ('go-http-client', 'Go'),
    ('python-requests', 'Python'),
    ('okhttp', 'OkHttp'),
    ('dart/', 'Dart'),
  ]) {
    if (ua.contains(key)) return name;
  }
  final os = switch (ua) {
    _ when ua.contains('iphone') => 'iOS',
    _ when ua.contains('ipad') => 'iPadOS',
    _ when ua.contains('android') => 'Android',
    _ when ua.contains('windows') => 'Windows',
    _ when ua.contains('cros') => 'ChromeOS',
    _ when ua.contains('mac os x') || ua.contains('macintosh') => 'macOS',
    _ when ua.contains('linux') => 'Linux',
    _ => null,
  };
  final browser = switch (ua) {
    _ when ua.contains('edg/') || ua.contains('edga/') || ua.contains('edgios/') => 'Edge',
    _ when ua.contains('opr/') || ua.contains('opera') => 'Opera',
    _ when ua.contains('samsungbrowser') => 'Samsung Internet',
    _ when ua.contains('firefox/') || ua.contains('fxios/') => 'Firefox',
    _ when ua.contains('chrome/') || ua.contains('crios/') => 'Chrome',
    _ when ua.contains('safari/') => 'Safari',
    _ => null,
  };
  final parts = [?browser, ?os];
  return parts.isEmpty ? null : parts.join(' · ');
}
