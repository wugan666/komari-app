import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komari/api/komari_client.dart';
import 'package:komari/api/komari_exception.dart';
import 'package:komari/features/panel/audit_log_page.dart';
import 'package:komari/features/panel/notification_settings_page.dart';
import 'package:komari/features/panel/offline_alerts_page.dart';
import 'package:komari/features/panel/panel_api.dart';
import 'package:komari/features/panel/panel_section.dart';
import 'package:komari/features/panel/panel_widgets.dart';
import 'package:komari/features/panel/push_devices_page.dart';
import 'package:komari/features/panel/sessions_page.dart';
import 'package:komari/flclash/ui/ui.dart' as ui;
import 'package:komari/l10n/l10n.dart';
import 'package:komari/models/instance.dart';
import 'package:komari/state/instances.dart';
import 'package:komari/state/nodes.dart';
import 'package:komari/state/providers.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef _Call = ({String method, Object? params});

/// Canned results by method; null for methods that return nothing.
Object? _result(String method, Map<String, dynamic>? params) => switch (method) {
  'admin:listClients' => [
    {'uuid': 'u2', 'name': 'Bravo', 'weight': 2, 'group': 'edge'},
    {'uuid': 'u1', 'name': 'Alpha', 'weight': 1, 'region': '🇯🇵'},
  ],
  'admin:listOfflineNotifications' => [
    {'client': 'u1', 'enable': true, 'grace_period': 300, 'last_notified': null},
  ],
  'admin:getSettings' => {
    'notification_enabled': true,
    'notification_method': 'telegram',
    'expire_notification_enabled': true,
    'expire_notification_lead_days': 7,
    'login_notification': true,
    'traffic_limit_percentage': 80.0,
  },
  'admin:getPushSettings' => {'enabled': true, 'has_private_key': true, 'device_count': 1},
  'admin:listPushDevices' => [
    {
      'token': 'ab' * 32,
      'name': 'Kai iPhone',
      'environment': 'development',
      'created_at': '2026-12-01T08:00:00Z',
      'last_seen_at': '2026-12-20T08:00:00.123456789Z',
    },
  ],
  'admin:testPush' => [
    {'token': 'abab…abab', 'name': 'Kai iPhone', 'status': 200},
  ],
  'admin:unregisterPushDevice' => {'removed': true},
  'admin:getSessions' => {
    'current': 'sess_me',
    'data': [
      {
        'session': 'sess_other',
        'id': 'sess_other',
        'user_agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/131.0.0.0 Safari/537.36',
        'ip': '198.51.100.7',
        'login_method': 'password',
        'latest_online': '2026-12-21T07:00:00Z',
        'expires': '2027-01-20T07:00:00Z',
        'created_at': '2026-12-20T07:00:00Z',
      },
      {
        'session': 'sess_me',
        'id': 'sess_me',
        'user_agent': 'Komari-App/2.0',
        'ip': '203.0.113.9',
        'login_method': 'password',
        'latest_online': '2026-12-21T08:00:00Z',
        'expires': '2027-01-20T08:00:00Z',
        'created_at': '2026-12-21T08:00:00Z',
      },
    ],
  },
  'admin:getLogs' => () {
    final page = int.parse(params?['page'] as String? ?? '1');
    final limit = int.parse(params?['limit'] as String? ?? '100');
    const total = 70;
    final start = (page - 1) * limit;
    return {
      'total': total,
      'logs': [
        for (var i = start; i < total && i < start + limit; i++)
          {
            'id': total - i,
            'ip': '192.0.2.1',
            'uuid': 'user-uuid-0000-1111',
            'message': 'Log entry ${total - i}',
            'msg_type': i.isEven ? 'info' : 'warn',
            'time': '2026-12-21T08:00:00Z',
          },
      ],
    };
  }(),
  _ => null,
};

/// 本地假主控：记录每次 JSON-RPC 调用的方法与参数
class _FakePanel {
  late HttpServer server;
  final calls = <_Call>[];

  /// Methods answered with "Method not found" (an older panel).
  final missing = <String>{};

  String get base => 'http://127.0.0.1:${server.port}';

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(_handle);
  }

  Future<void> _handle(HttpRequest request) async {
    final body = jsonDecode(await utf8.decodeStream(request)) as Map<String, dynamic>;
    final method = body['method'] as String;
    final params = body['params'];
    calls.add((method: method, params: params));
    final reply = missing.contains(method)
        ? {
            'jsonrpc': '2.0',
            'id': body['id'],
            'error': {'code': -32601, 'message': 'Method not found'},
          }
        : {'jsonrpc': '2.0', 'id': body['id'], 'result': _result(method, params as Map<String, dynamic>?)};
    request.response
      ..statusCode = 200
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(reply));
    await request.response.close();
  }
}

/// The same canned panel for widget tests, answered in-process (no sockets in fake async).
class _FakeAdapter implements HttpClientAdapter {
  final calls = <_Call>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final body = jsonDecode(options.data as String) as Map<String, dynamic>;
    final method = body['method'] as String;
    final params = body['params'] as Map<String, dynamic>?;
    calls.add((method: method, params: params));
    return ResponseBody.fromString(
      jsonEncode({'jsonrpc': '2.0', 'id': body['id'], 'result': _result(method, params)}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void _expectCall(_Call call, String method, Object? params) {
  expect(call.method, method);
  expect(call.params, params);
}

const _instance = Instance(id: 'lab', name: 'lab', baseUrl: 'http://127.0.0.1:9', authMode: AuthMode.password);

class _FakeInstances extends InstancesNotifier {
  @override
  InstancesState build() => const InstancesState(list: [_instance], selectedId: 'lab');
}

/// Fixed nodes state without the polling timers.
class _FakeNodes extends NodesNotifier {
  @override
  NodesState build() => const NodesState(loading: false);
}

Future<_FakeAdapter> _pump(WidgetTester tester, Widget page) async {
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  final shared = await SharedPreferences.getInstance();
  final adapter = _FakeAdapter();
  final client = KomariClient(instance: _instance, credential: 'tok', dio: Dio()..httpClientAdapter = adapter);
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(shared),
        instancesProvider.overrideWith(_FakeInstances.new),
        clientProvider.overrideWithValue(client),
        nodesProvider.overrideWith(_FakeNodes.new),
      ],
      child: PrismApp(
        navigatorKey: rootNavigatorKey,
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          AppUiLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => ViewScope(size: MediaQuery.sizeOf(context), isMobile: true, child: child!),
        onGenerateRoute: (settings) => HomeRoute(settings: settings, builder: (_) => page),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return adapter;
}

void main() {
  final panel = _FakePanel();
  late PanelApi api;

  HttpOverrides? overrides;
  setUpAll(() async {
    // testWidgets below installs the test binding, whose HttpClient answers every request with 400.
    overrides = HttpOverrides.current;
    HttpOverrides.global = null;
    await panel.start();
    api = PanelApi(
      KomariClient(
        instance: Instance(id: 'i', name: 'i', baseUrl: panel.base, authMode: AuthMode.password),
        credential: 'tok',
        dio: Dio(BaseOptions(validateStatus: (_) => true)),
      ),
    );
  });
  tearDownAll(() async {
    HttpOverrides.global = overrides;
    await panel.server.close(force: true);
  });
  setUp(() {
    panel.calls.clear();
    panel.missing.clear();
  });

  group('offline alerts', () {
    test('editOfflineNotification wraps the list in "notifications"', () async {
      await api.editOfflineAlerts([
        const OfflineAlert(client: 'u1', enable: true, gracePeriod: 300),
        const OfflineAlert(client: 'u2', gracePeriod: 60),
      ]);
      _expectCall(panel.calls.single, 'admin:editOfflineNotification', {
        'notifications': [
          {'client': 'u1', 'enable': true, 'grace_period': 300},
          {'client': 'u2', 'enable': false, 'grace_period': 60},
        ],
      });
    });

    test('enable and disable send { uuids }', () async {
      await api.setOfflineAlertsEnabled(['u1', 'u2'], true);
      await api.setOfflineAlertsEnabled(['u3'], false);
      expect(panel.calls.length, 2);
      _expectCall(panel.calls[0], 'admin:enableOfflineNotification', {
        'uuids': ['u1', 'u2'],
      });
      _expectCall(panel.calls[1], 'admin:disableOfflineNotification', {
        'uuids': ['u3'],
      });
    });

    test('empty batches send nothing', () async {
      await api.editOfflineAlerts(const []);
      await api.setOfflineAlertsEnabled(const [], true);
      expect(panel.calls, isEmpty);
    });

    test('list parses rows; clients come in weight order', () async {
      final alerts = await api.listOfflineAlerts();
      expect(alerts['u1']?.enable, isTrue);
      expect(alerts['u1']?.gracePeriod, 300);
      expect(alerts.containsKey('u2'), isFalse);
      expect(const OfflineAlert(client: 'u2').gracePeriod, OfflineAlert.defaultGrace);
      final nodes = await api.listClients();
      expect(nodes.map((n) => n.uuid), ['u1', 'u2']);
    });
  });

  group('settings', () {
    final current = {'login_notification': true, 'expire_notification_lead_days': 7, 'traffic_limit_percentage': 80.0};

    test('editSettings sends only the changed keys', () async {
      final sent = await api.editSettings({
        'login_notification': false,
        'expire_notification_lead_days': 7,
        'traffic_limit_percentage': 80,
      }, current: current);
      expect(sent, {'login_notification': false});
      _expectCall(panel.calls.single, 'admin:editSettings', {'login_notification': false});
    });

    test('nothing changed sends nothing', () async {
      await api.editSettings({'login_notification': true}, current: current);
      expect(panel.calls, isEmpty);
    });

    test('a key the panel did not return counts as changed', () {
      expect(changedSettings(current, {'notification_enabled': true}), {'notification_enabled': true});
    });

    test('getSettings and test message', () async {
      final settings = await api.getSettings();
      expect(settings.notificationMethod, 'telegram');
      expect(settings.trafficLimitPercentage, 80);
      await api.testSendMessage();
      _expectCall(panel.calls.last, 'admin:testSendMessage', null);
    });
  });

  group('sessions', () {
    test('deleteSession sends { session }', () async {
      await api.deleteSession('sess_abc');
      _expectCall(panel.calls.single, 'admin:deleteSession', {'session': 'sess_abc'});
    });

    test('deleteAllSessions takes no params', () async {
      await api.deleteAllSessions();
      _expectCall(panel.calls.single, 'admin:deleteAllSessions', null);
    });

    test('getSessions marks the current one', () async {
      final list = await api.getSessions();
      expect(list.sessions.where(list.isCurrent).map((s) => s.id), ['sess_me']);
      expect(const SessionList(current: '', sessions: []).isCurrent(list.sessions.first), isFalse);
      expect(PanelSession({'session': redactedValue}).deletable, isFalse);
    });
  });

  group('logs', () {
    test('getLogs pages with string limit and page', () async {
      final first = await api.getLogs();
      expect(panel.calls.single.params, {'limit': '50', 'page': '1'});
      expect(first.total, 70);
      expect(first.logs.length, 50);
      expect(first.logs.first.message, 'Log entry 70');
      expect(first.logs.first.type, 'info');

      final second = await api.getLogs(page: 2, limit: 50, type: 'warn', query: ' ssh ');
      expect(panel.calls.last.params, {'limit': '50', 'page': '2', 'msg_type': 'warn', 'q': 'ssh'});
      expect(second.logs.length, 20);
    });
  });

  group('push', () {
    test('test, remove and list', () async {
      final devices = await api.listPushDevices();
      expect(devices.single.isDevelopment, isTrue);
      expect(devices.single.lastSeenAt, isNotNull);
      final results = await api.testPush(token: devices.single.token);
      expect(results.single.ok, isTrue);
      expect(panel.calls.last.params, {'token': 'ab' * 32});
      await api.testPush();
      expect(panel.calls.last.params, <String, dynamic>{});
      expect(await api.unregisterPushDevice('ab' * 32), isTrue);
      _expectCall(panel.calls.last, 'admin:unregisterPushDevice', {'token': 'ab' * 32});
    });
  });

  test('an older panel is "unsupported"', () async {
    panel.missing.add('admin:getSessions');
    await expectLater(
      api.getSessions(),
      throwsA(isA<KomariException>().having((e) => e.isUnsupported, 'isUnsupported', isTrue)),
    );
  });

  group('helpers', () {
    test('userAgentLabel', () {
      expect(userAgentLabel('Komari-App/2.0'), 'Komari App');
      expect(
        userAgentLabel('Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/131.0 Safari/537.36'),
        'Chrome · Windows',
      );
      expect(
        userAgentLabel('Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) Version/18.0 Mobile Safari/604.1'),
        'Safari · iOS',
      );
      expect(userAgentLabel('Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0) Firefox/133.0'), 'Firefox · macOS');
      expect(userAgentLabel('curl/8.5.0'), 'curl');
      expect(userAgentLabel(''), isNull);
    });

    test('durations and relative times', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(panelDuration(l10n, 45), '45 s');
      expect(panelDuration(l10n, 180), '3 min');
      expect(panelDuration(l10n, 90), '1 min 30 s');
      expect(panelDuration(l10n, 7200), '2 h');
      final now = DateTime(2026, 12, 21, 12);
      expect(panelRelativeTime(l10n, now.subtract(const Duration(seconds: 20)), now: now), 'just now');
      expect(panelRelativeTime(l10n, now.subtract(const Duration(minutes: 5)), now: now), '5 min ago');
      expect(panelRelativeTime(l10n, now.subtract(const Duration(days: 2)), now: now), '2 d ago');
    });
  });

  group('pages', () {
    testWidgets('section lists the admin pages', (tester) async {
      await _pump(
        tester,
        const ui.Scaffold(
          title: 'Settings',
          body: SectionsView(children: [PanelAdminSection()]),
        ),
      );
      expect(find.text('Panel administration'), findsOneWidget);
      for (final title in ['Offline alerts', 'Notification settings', 'Push devices', 'Sessions', 'Audit log']) {
        expect(find.text(title), findsOneWidget);
      }
    });

    testWidgets('offline alerts: toggle and edit the grace period', (tester) async {
      final adapter = await _pump(tester, const OfflineAlertsPage());
      expect(find.text('🇯🇵 Alpha'), findsOneWidget);
      expect(find.text('Grace 5 min'), findsOneWidget);
      expect(find.text('Off'), findsOneWidget);

      await tester.tap(find.byType(ui.Switch).last);
      await tester.pumpAndSettle();
      _expectCall(adapter.calls.last, 'admin:enableOfflineNotification', {
        'uuids': ['u2'],
      });

      await tester.tap(find.text('🇯🇵 Alpha'));
      await tester.pumpAndSettle();
      expect(find.text('Grace period'), findsOneWidget);
      await tester.tap(find.text('10 min'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      _expectCall(adapter.calls.last, 'admin:editOfflineNotification', {
        'notifications': [
          {'client': 'u1', 'enable': true, 'grace_period': 600},
        ],
      });
      expect(find.text('Grace 10 min'), findsOneWidget);
    });

    testWidgets('notification settings: switch saves one key', (tester) async {
      final adapter = await _pump(tester, const NotificationSettingsPage());
      expect(find.text('telegram'), findsOneWidget);
      expect(find.text('7 days'), findsOneWidget);
      expect(find.text('80%'), findsOneWidget);
      await tester.tap(find.text('Sign-in alerts'));
      await tester.pumpAndSettle();
      _expectCall(adapter.calls.last, 'admin:editSettings', {'login_notification': false});
    });

    testWidgets('push devices list', (tester) async {
      await _pump(tester, const PushDevicesPage());
      expect(find.text('Kai iPhone'), findsOneWidget);
      expect(find.text('Development'), findsOneWidget);
    });

    testWidgets('sessions mark this app', (tester) async {
      await _pump(tester, const SessionsPage());
      expect(find.text('Komari App'), findsOneWidget);
      expect(find.text('This session'), findsOneWidget);
      expect(find.text('Chrome · Windows'), findsOneWidget);
      expect(find.text('Sign out other sessions'), findsOneWidget);
      expect(find.text('Sign out all sessions'), findsOneWidget);
    });

    testWidgets('audit log loads the next page on scroll', (tester) async {
      final adapter = await _pump(tester, const AuditLogPage());
      expect(find.text('Log entry 70'), findsOneWidget);
      expect(adapter.calls.single.params, {'limit': '50', 'page': '1'});
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -30000));
      await tester.pumpAndSettle();
      expect(adapter.calls.last.params, {'limit': '50', 'page': '2'});
      await tester.scrollUntilVisible(find.text('70 of 70 entries'), 500, scrollable: find.byType(Scrollable).first);
      expect(find.text('70 of 70 entries'), findsOneWidget);
    });
  });
}
