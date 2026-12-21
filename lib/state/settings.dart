import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/prism_ui.dart' show ColorStyle, ThemeMode;

import 'providers.dart';

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.seedColor = 0xFF2563EB,
    this.colorStyle = ColorStyle.soft,
    this.locale,
    this.liquidGlass = true,
  });

  final ThemeMode themeMode;
  final int seedColor;
  final ColorStyle colorStyle;

  /// null 跟随系统；'zh' / 'zh_Hant' / 'en'
  final String? locale;
  final bool liquidGlass;

  Locale? get localeValue => switch (locale) {
    'zh' => const Locale('zh'),
    'zh_Hant' => const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
    'en' => const Locale('en'),
    _ => null,
  };

  AppSettings copyWith({
    ThemeMode? themeMode,
    int? seedColor,
    ColorStyle? colorStyle,
    String? locale,
    bool clearLocale = false,
    bool? liquidGlass,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    seedColor: seedColor ?? this.seedColor,
    colorStyle: colorStyle ?? this.colorStyle,
    locale: clearLocale ? null : (locale ?? this.locale),
    liquidGlass: liquidGlass ?? this.liquidGlass,
  );

  Map<String, dynamic> toJson() => {
    'themeMode': themeMode.name,
    'seedColor': seedColor,
    'colorStyle': colorStyle.name,
    'locale': locale,
    'liquidGlass': liquidGlass,
  };

  static AppSettings fromJsonString(String? raw) {
    if (raw == null) return const AppSettings();
    try {
      return AppSettings.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      return const AppSettings();
    }
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    themeMode: ThemeMode.values.firstWhere((m) => m.name == json['themeMode'], orElse: () => ThemeMode.system),
    seedColor: json['seedColor'] as int? ?? 0xFF2563EB,
    colorStyle: ColorStyle.values.firstWhere((s) => s.name == json['colorStyle'], orElse: () => ColorStyle.soft),
    locale: json['locale'] as String?,
    liquidGlass: json['liquidGlass'] as bool? ?? true,
  );
}

abstract final class SettingsKeys {
  static const settings = 'settings.v1';
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

class SettingsNotifier extends Notifier<AppSettings> {
  static const _key = SettingsKeys.settings;

  @override
  AppSettings build() => AppSettings.fromJsonString(ref.watch(prefsProvider).getString(_key));

  void update(AppSettings Function(AppSettings) change) {
    state = change(state);
    ref.read(prefsProvider).setString(_key, jsonEncode(state.toJson()));
  }
}
