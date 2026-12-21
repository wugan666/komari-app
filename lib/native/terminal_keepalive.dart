import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';

/// Keeps open terminals connected while the app is in the background.
///
/// - Android: a foreground service, with its ongoing notification, stops the
///   system from freezing the process, so the WebSocket stays up while
///   another app is in front.
/// - iOS: a background task buys the half minute iOS allows; past that the
///   app is suspended and the session reattaches on return (the panel keeps
///   a dropped session for 30 minutes, the shell running on).
abstract final class TerminalKeepAlive {
  static const _channel = MethodChannel('komari/terminal');
  static final _open = <Object, String>{};
  static String? _sent;
  static String _channelName = '';
  static String _title = '';

  static bool get supported => Platform.isAndroid || Platform.isIOS;

  /// [owner] has a live session on the node [name].
  static void hold(Object owner, String name, {required String channel, required String title}) {
    if (!supported || _open[owner] == name) return;
    _open[owner] = name;
    _channelName = channel;
    _title = title;
    _update();
  }

  static void release(Object owner) {
    if (_open.remove(owner) == null) return;
    _update();
  }

  static void _update() {
    final text = _open.values.toSet().join(', ');
    final key = _open.isEmpty ? '' : '$_title|$text';
    if (key == _sent) return;
    _sent = key;
    unawaited(
      _channel
          .invokeMethod<void>('update', {
            'active': _open.isNotEmpty,
            'channel': _channelName,
            'title': _title,
            'text': text,
          })
          .catchError((Object _) {}),
    );
  }
}
