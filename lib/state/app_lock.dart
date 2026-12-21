import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import 'providers.dart';

/// The app lock: fingerprint, face or the device's own passcode to open the
/// app, again after it was away for [after].
class AppLockSettings {
  const AppLockSettings({this.enabled = false, this.after = Duration.zero});

  final bool enabled;
  final Duration after;

  static const choices = [Duration.zero, Duration(minutes: 1), Duration(minutes: 5), Duration(minutes: 15)];
}

enum AppLockResult { done, unavailable, cancelled }

/// How an unlock went. Unavailable: the device has no way left to check
/// anyone (its passcode was removed).
enum UnlockOutcome { passed, failed, unavailable }

final appLockProvider = NotifierProvider<AppLockNotifier, AppLockSettings>(AppLockNotifier.new);

class AppLockNotifier extends Notifier<AppLockSettings> {
  static const _enabledKey = 'security.lock';
  static const _afterKey = 'security.lockAfter';
  static const _security = MethodChannel('komari/security');
  static final _auth = LocalAuthentication();
  static bool _authenticating = false;

  /// local_auth covers Android, iOS, macOS and Windows; not Linux.
  static bool get supported => Platform.isAndroid || Platform.isIOS || Platform.isMacOS || Platform.isWindows;

  /// A prompt is up: the app goes inactive (or, for the device passcode on
  /// older Android, to the background) without the user leaving.
  static bool get authenticating => _authenticating;

  @override
  AppLockSettings build() {
    final prefs = ref.watch(prefsProvider);
    final settings = AppLockSettings(
      enabled: supported && (prefs.getBool(_enabledKey) ?? false),
      after: Duration(seconds: prefs.getInt(_afterKey) ?? 0),
    );
    _applyPrivacy(settings.enabled);
    return settings;
  }

  /// Turning the lock on asks for the device's unlock first, so that nobody
  /// locks themselves out with a method that doesn't work.
  Future<AppLockResult> setEnabled(bool value, {required String reason}) async {
    if (value) {
      if (!await isAvailable()) return AppLockResult.unavailable;
      if (!await authenticate(reason)) return AppLockResult.cancelled;
    }
    await ref.read(prefsProvider).setBool(_enabledKey, value);
    state = AppLockSettings(enabled: value, after: state.after);
    _applyPrivacy(value);
    return AppLockResult.done;
  }

  Future<void> setAfter(Duration value) async {
    await ref.read(prefsProvider).setInt(_afterKey, value.inSeconds);
    state = AppLockSettings(enabled: state.enabled, after: value);
  }

  static Future<bool> isAvailable() async {
    if (!supported) return false;
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticate(String reason) async => await unlock(reason) == UnlockOutcome.passed;

  static Future<UnlockOutcome> unlock(String reason) async {
    if (_authenticating) return UnlockOutcome.failed;
    _authenticating = true;
    try {
      if (!await isAvailable()) return UnlockOutcome.unavailable;
      return await _auth.authenticate(localizedReason: reason) ? UnlockOutcome.passed : UnlockOutcome.failed;
    } catch (_) {
      // Lockouts and cancels leave the device able to check; a removed
      // passcode doesn't.
      return await isAvailable() ? UnlockOutcome.failed : UnlockOutcome.unavailable;
    } finally {
      _authenticating = false;
    }
  }

  /// The device can no longer check anyone: a lock nobody can open would
  /// shut its owner out for good, so it goes off.
  Future<void> disableUnavailable() async {
    await ref.read(prefsProvider).setBool(_enabledKey, false);
    state = AppLockSettings(after: state.after);
    _applyPrivacy(false);
  }

  /// Android 13+: recents show no snapshot of the app while the lock is on
  /// (screenshots stay allowed). iOS gets the cover from LockGate.
  static void _applyPrivacy(bool enabled) {
    if (!Platform.isAndroid) return;
    unawaited(_security.invokeMethod<void>('setPrivate', {'private': enabled}).catchError((Object _) {}));
  }
}
