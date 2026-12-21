import 'dart:ffi' show Abi;

import 'package:flutter_test/flutter_test.dart';
import 'package:komari/state/update_check.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _json = {
  'tag_name': 'v2.5.0',
  'html_url': 'https://github.com/wugan666/komari-app/releases/tag/v2.5.0',
  'body': '## 2.5.0\n\n**新功能**\n- 检查 `更新`\n- [链接](https://x)\n',
  'assets': [
    {'name': 'Komari-2.5.0-android-arm64-v8a.apk', 'browser_download_url': 'https://d/arm64.apk'},
    {'name': 'Komari-2.5.0-android-universal.apk', 'browser_download_url': 'https://d/universal.apk'},
    {'name': 'Komari-2.5.0-macos.dmg', 'browser_download_url': 'https://d/mac.dmg'},
  ],
};

void main() {
  test('isNewer', () {
    expect(UpdateChecker.isNewer('2.5.0', '2.4.0'), isTrue);
    expect(UpdateChecker.isNewer('v2.10.0', '2.9.9'), isTrue);
    expect(UpdateChecker.isNewer('2.4.1', '2.4.0+27'), isTrue);
    expect(UpdateChecker.isNewer('2.4', '2.4.0'), isFalse);
    expect(UpdateChecker.isNewer('2.4.0', '2.4.0'), isFalse);
    expect(UpdateChecker.isNewer('2.3.9', '2.4.0'), isFalse);
  });

  test('release from GitHub JSON', () {
    final release = AppRelease.fromJson(_json);
    expect(release.version, '2.5.0');
    expect(release.apkFor(Abi.androidArm64), 'https://d/arm64.apk');
    expect(release.apkFor(Abi.androidX64), 'https://d/universal.apk');
    expect(release.summary, '新功能\n• 检查 更新\n• 链接');
  });

  group('checkIfDue', () {
    late SharedPreferences prefs;
    var calls = 0;
    var now = DateTime(2026, 12, 22, 8);

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      calls = 0;
      now = DateTime(2026, 12, 22, 8);
    });

    UpdateChecker checker({bool fail = false}) => UpdateChecker(
      prefs,
      now: () => now,
      fetch: () async {
        calls++;
        if (fail) throw Exception('offline');
        return AppRelease.fromJson(_json);
      },
    );

    test('at most every 12 hours', () async {
      expect((await checker().checkIfDue('2.4.0'))?.version, '2.5.0');
      now = now.add(const Duration(hours: 11));
      expect(await checker().checkIfDue('2.4.0'), isNull);
      expect(calls, 1);
      now = now.add(const Duration(hours: 2));
      expect(await checker().checkIfDue('2.4.0'), isNotNull);
      expect(calls, 2);
    });

    test('skipped version and up-to-date stay quiet', () async {
      await checker().skip('2.5.0');
      expect(await checker().checkIfDue('2.4.0'), isNull);
      now = now.add(const Duration(days: 1));
      await prefs.remove('update.skipped');
      expect(await checker().checkIfDue('2.5.0'), isNull);
      expect(calls, 2);
    });

    test('auto off never fetches; errors are swallowed', () async {
      await prefs.setBool(UpdateChecker.autoKey, false);
      expect(await checker().checkIfDue('2.4.0'), isNull);
      expect(calls, 0);
      await prefs.setBool(UpdateChecker.autoKey, true);
      expect(await checker(fail: true).checkIfDue('2.4.0'), isNull);
      expect(calls, 1);
      await expectLater(checker(fail: true).check('2.4.0'), throwsException);
    });
  });
}
