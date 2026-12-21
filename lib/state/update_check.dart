import 'dart:async';
import 'dart:ffi' show Abi;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/komari_client.dart';
import '../util/json.dart';
import 'providers.dart';

/// GitHub 上的一个 Release
@immutable
class AppRelease {
  const AppRelease({required this.version, required this.pageUrl, this.notes = '', this.assets = const {}});

  factory AppRelease.fromJson(Map<String, dynamic> json) {
    final tag = asString(json['tag_name']) ?? '';
    return AppRelease(
      version: tag.replaceFirst(RegExp('^[vV]'), ''),
      pageUrl: asString(json['html_url']) ?? UpdateChecker.releasesPage,
      notes: asString(json['body']) ?? '',
      assets: {
        for (final asset in asList(json['assets']))
          if (asString(asMap(asset)['name']) case final String name)
            if (asString(asMap(asset)['browser_download_url']) case final String url) name: url,
      },
    );
  }

  /// 去掉 v 前缀的版本号，如 2.5.0
  final String version;
  final String pageUrl;
  final String notes;

  /// 附件名 → 下载地址
  final Map<String, String> assets;

  /// 安卓按当前进程的 CPU 架构选 APK，找不到时用通用包
  String? apkFor(Abi abi) {
    final suffix = switch (abi) {
      Abi.androidArm64 => 'arm64-v8a',
      Abi.androidArm => 'armeabi-v7a',
      Abi.androidX64 => 'x86_64',
      _ => 'universal',
    };
    String? find(String s) {
      for (final MapEntry(:key, :value) in assets.entries) {
        if (key.endsWith('-android-$s.apk')) return value;
      }
      return null;
    }

    return find(suffix) ?? find('universal');
  }

  /// 下载地址：安卓直接下载对应的 APK，其他平台打开 Release 页面
  String get downloadUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return apkFor(Abi.current()) ?? pageUrl;
    return pageUrl;
  }

  /// 更新说明的纯文本版：去掉 Markdown 标记，最多 1500 字
  String get summary {
    final lines = <String>[];
    for (final raw in notes.replaceAll('\r\n', '\n').split('\n')) {
      var line = raw.trimRight();
      if (RegExp(r'^#+\s*v?\d+\.\d+').hasMatch(line)) continue; // "## 2.5.0" 标题和对话框标题重复
      line = line
          .replaceFirst(RegExp(r'^#+\s*'), '')
          .replaceFirstMapped(RegExp(r'^(\s*)[-*]\s+'), (m) => '${m[1]}• ')
          .replaceAll('**', '')
          .replaceAll('`', '');
      line = line.replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]+\)'), (m) => m.group(1)!);
      lines.add(line);
    }
    final text = lines.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
    return text.length > 1500 ? '${text.substring(0, 1500)}…' : text;
  }
}

/// 检查 GitHub 上的新版本。自动检查每 12 小时最多一次，只发一个匿名请求（不带任何账号或面板信息）。
class UpdateChecker {
  UpdateChecker(this._prefs, {Future<AppRelease> Function()? fetch, DateTime Function()? now})
    : _fetch = fetch ?? fetchLatest,
      _now = now ?? DateTime.now;

  static const repo = 'wugan666/komari-app';
  static const releasesPage = 'https://github.com/$repo/releases';
  static const autoKey = 'update.auto';
  static const _lastCheckKey = 'update.lastCheck';
  static const _skippedKey = 'update.skipped';
  static const interval = Duration(hours: 12);

  final SharedPreferences _prefs;
  final Future<AppRelease> Function() _fetch;
  final DateTime Function() _now;

  bool get auto => _prefs.getBool(autoKey) ?? true;

  /// 启动时调用：开着自动检查、离上次超过 12 小时才联网；有新版本且没被跳过时返回，出错时安静地返回 null
  Future<AppRelease?> checkIfDue(String current) async {
    if (!auto) return null;
    final now = _now();
    final last = _prefs.getInt(_lastCheckKey);
    if (last != null && now.difference(DateTime.fromMillisecondsSinceEpoch(last)) < interval) return null;
    await _prefs.setInt(_lastCheckKey, now.millisecondsSinceEpoch);
    try {
      final release = await _fetch();
      if (isNewer(release.version, current) && _prefs.getString(_skippedKey) != release.version) return release;
    } catch (e) {
      debugPrint('update check failed: $e');
    }
    return null;
  }

  /// 手动检查：有新版本返回，没有返回 null，网络出错时抛出
  Future<AppRelease?> check(String current) async {
    final release = await _fetch();
    await _prefs.setInt(_lastCheckKey, _now().millisecondsSinceEpoch);
    return isNewer(release.version, current) ? release : null;
  }

  Future<void> skip(String version) => _prefs.setString(_skippedKey, version);

  /// [latest] 是否比 [current] 新；只比较数字部分，忽略 v 前缀和 +构建号
  static bool isNewer(String latest, String current) {
    List<int> parts(String v) => v
        .trim()
        .replaceFirst(RegExp('^[vV]'), '')
        .split(RegExp('[+-]'))
        .first
        .split('.')
        .map((p) => int.tryParse(p) ?? 0)
        .toList();
    final a = parts(latest);
    final b = parts(current);
    for (var i = 0; i < a.length || i < b.length; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x != y) return x > y;
    }
    return false;
  }

  static Future<AppRelease> fetchLatest() async {
    final dio = Dio(
      BaseOptions(connectTimeout: const Duration(seconds: 10), receiveTimeout: const Duration(seconds: 15)),
    );
    try {
      final response = await dio.get<Map<String, dynamic>>(
        'https://api.github.com/repos/$repo/releases/latest',
        options: Options(headers: {'Accept': 'application/vnd.github+json', 'User-Agent': KomariClient.userAgent}),
      );
      return AppRelease.fromJson(response.data ?? const {});
    } finally {
      dio.close();
    }
  }
}

final updateCheckerProvider = Provider<UpdateChecker>((ref) => UpdateChecker(ref.watch(prefsProvider)));

/// 自动检查更新开关
class UpdateAutoNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(updateCheckerProvider).auto;

  Future<void> set(bool value) async {
    state = value;
    await ref.read(prefsProvider).setBool(UpdateChecker.autoKey, value);
  }
}

final updateAutoProvider = NotifierProvider<UpdateAutoNotifier, bool>(UpdateAutoNotifier.new);
