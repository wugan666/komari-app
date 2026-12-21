import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:komari/api/komari_client.dart';
import 'package:komari/models/instance.dart';
import 'package:komari/models/node.dart';
import 'package:komari/state/nodes.dart';

/// A panel that answers common:getMe as Komari does: 200 either way, and
/// logged_in false for a caller it takes for a guest.
Future<HttpServer> _panel({required Object? Function(String? cookie, String? auth) me}) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    final rpc = jsonDecode(await utf8.decodeStream(request)) as Map<String, dynamic>;
    final result = rpc['method'] == 'common:getMe'
        ? me(request.headers.value(HttpHeaders.cookieHeader), request.headers.value(HttpHeaders.authorizationHeader))
        : null;
    request.response
      ..statusCode = 200
      ..headers.contentType = ContentType.json
      ..write(
        jsonEncode(
          result == null
              ? {
                  'jsonrpc': '2.0',
                  'id': rpc['id'],
                  'error': {'code': -32601, 'message': 'Method not found'},
                }
              : {'jsonrpc': '2.0', 'id': rpc['id'], 'result': result},
        ),
      );
    await request.response.close();
  });
  return server;
}

KomariClient _client(HttpServer server, AuthMode mode, String? credential) => KomariClient(
  instance: Instance(id: 'i', name: '', baseUrl: 'http://127.0.0.1:${server.port}', authMode: mode),
  credential: credential,
);

void main() {
  group('session check', () {
    test('a session the panel no longer knows reads as lost', () async {
      final server = await _panel(me: (cookie, _) => {'logged_in': cookie?.contains('good') ?? false});
      addTearDown(server.close);
      expect(await _client(server, AuthMode.password, 'good').sessionLost(), isFalse);
      expect(await _client(server, AuthMode.password, 'expired').sessionLost(), isTrue);
    });

    test('guests are never checked, unknown answers are not lost', () async {
      final server = await _panel(me: (_, _) => {'logged_in': false});
      addTearDown(server.close);
      expect(await _client(server, AuthMode.guest, null).sessionLost(), isFalse);
      final old = await _panel(me: (_, _) => null);
      addTearDown(old.close);
      expect(await _client(old, AuthMode.apiKey, 'k').sessionLost(), isFalse);
    });
  });

  group('stale data', () {
    final node = Node({'uuid': 'u1', 'name': 'n'});

    test('a single miss right after a refresh is not stale', () {
      final state = NodesState(nodes: [node], loading: false, error: 'timeout', updatedAt: DateTime.now());
      expect(state.isStale, isFalse);
    });

    test('old data with an error is stale; a lost login at once', () {
      final old = DateTime.now().subtract(const Duration(seconds: 30));
      expect(NodesState(nodes: [node], loading: false, error: 'x', updatedAt: old).isStale, isTrue);
      expect(
        NodesState(nodes: [node], loading: false, error: 'x', updatedAt: DateTime.now(), authLost: true).isStale,
        isTrue,
      );
      expect(NodesState(nodes: [node], loading: false, updatedAt: old).isStale, isFalse);
      expect(NodesState(loading: false, error: 'x', updatedAt: old).isStale, isFalse);
    });

    test('a successful refresh clears the lost login', () {
      final lost = NodesState(nodes: [node], error: 'x', authLost: true);
      expect(lost.copyWith(clearError: true).authLost, isFalse);
    });
  });
}
