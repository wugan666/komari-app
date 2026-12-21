import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../native/background.dart';
import '../../native/background_running.dart';
import '../../native/push.dart';
import '../../state/app_lock.dart';
import '../../state/instances.dart';
import '../../state/notify_settings.dart';
import '../../state/settings.dart';
import '../../state/update_check.dart';
import '../../widgets/dialogs.dart';
import '../instances/instances_page.dart';
import '../panel/panel_section.dart';
import '../ssh/ssh_keys_page.dart';
import '../ssh/ssh_terminal_page.dart';
import 'update_dialog.dart';
import '../../widgets/value_text.dart';

const _seedColors = <int>[
  0xFF2563EB, // 蓝
  0xFF0EA5E9, // 天蓝
  0xFF14B8A6, // 青
  0xFF22C55E, // 绿
  0xFFEAB308, // 黄
  0xFFF97316, // 橙
  0xFFEF4444, // 红
  0xFFEC4899, // 粉
  0xFF8B5CF6, // 紫
  0xFF64748B, // 灰
];

final _packageInfoProvider = FutureProvider<PackageInfo>((ref) => PackageInfo.fromPlatform());

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  bool get _isIos => defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(settingsProvider);
    final settingsNotifier = ref.read(settingsProvider.notifier);
    final instance = ref.watch(instancesProvider.select((s) => s.selected));
    final info = ref.watch(_packageInfoProvider).value;

    String styleLabel(ColorStyle style) => switch (style) {
      ColorStyle.vivid => l10n.settingsStyleVivid,
      ColorStyle.tinted => l10n.settingsStyleTinted,
      ColorStyle.soft => l10n.settingsStyleSoft,
      ColorStyle.monochrome => l10n.settingsStyleMonochrome,
    };
    String modeLabel(ThemeMode mode) => switch (mode) {
      ThemeMode.system => l10n.settingsThemeSystem,
      ThemeMode.light => l10n.settingsThemeLight,
      ThemeMode.dark => l10n.settingsThemeDark,
    };
    String localeLabel(String? locale) => switch (locale) {
      'zh' => '简体中文',
      'zh_Hant' => '繁體中文',
      'en' => 'English',
      _ => l10n.settingsLanguageSystem,
    };

    return Scaffold(
      title: l10n.navSettings,
      body: SectionsView(
        bottom: 120,
        children: [
          generateSection(
            title: l10n.settingsPanel,
            items: [
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.layers),
                title: Text(l10n.settingsManageInstances),
                subtitle: instance == null ? null : Text(instance.displayName),
                widget: const InstancesPage(),
              ),
            ],
          ),
          const PanelAdminSection(),
          generateSection(
            title: l10n.manageTools,
            items: [
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.keyboard),
                title: Text(l10n.sshTitle),
                subtitle: Text(l10n.sshEntryHint),
                widget: const SshTerminalPage(),
              ),
              ListItem.open(
                leading: const GlyphIcon(AppGlyphs.key),
                title: Text(l10n.sshKeysTitle),
                widget: const SshKeysPage(),
              ),
            ],
          ),
          generateSection(
            title: l10n.settingsAppearance,
            items: [
              ListItem<ThemeMode>.options(
                leading: const GlyphIcon(AppGlyphs.sun),
                title: Text(l10n.settingsThemeMode),
                options: ThemeMode.values,
                value: settings.themeMode,
                textBuilder: modeLabel,
                onChanged: (v) => settingsNotifier.update((s) => s.copyWith(themeMode: v)),
              ),
              ListItem<ColorStyle>.options(
                leading: const GlyphIcon(AppGlyphs.palette),
                title: Text(l10n.settingsColorStyle),
                options: ColorStyle.values,
                value: settings.colorStyle,
                textBuilder: styleLabel,
                onChanged: (v) => settingsNotifier.update((s) => s.copyWith(colorStyle: v)),
              ),
              ListItem(
                leading: const GlyphIcon(AppGlyphs.paintbrush),
                title: Text(l10n.settingsSeedColor),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final color in _seedColors)
                        GestureDetector(
                          onTap: () => settingsNotifier.update((s) => s.copyWith(seedColor: color)),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: Color(color),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: settings.seedColor == color
                                    ? context.colorScheme.onSurface
                                    : const Color(0x00000000),
                                width: 2.5,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              ListItem.toggle(
                leading: const GlyphIcon(AppGlyphs.liquidGlass),
                title: Text(l10n.settingsLiquidGlass),
                value: settings.liquidGlass,
                onChanged: (v) => settingsNotifier.update((s) => s.copyWith(liquidGlass: v)),
              ),
              ListItem<String?>.options(
                leading: const GlyphIcon(AppGlyphs.language),
                title: Text(l10n.settingsLanguage),
                options: const [null, 'zh', 'zh_Hant', 'en'],
                value: settings.locale,
                textBuilder: localeLabel,
                onChanged: (v) =>
                    settingsNotifier.update((s) => v == null ? s.copyWith(clearLocale: true) : s.copyWith(locale: v)),
              ),
            ],
          ),
          if (AppLockNotifier.supported) const _SecuritySection(),
          // Desktop has neither push nor background checks.
          if (_isIos) const _IosPushSection() else if (BackgroundService.supported) const _AndroidNotifySection(),
          generateSection(
            title: l10n.settingsAbout,
            footer: l10n.settingsCreditsFooter,
            last: true,
            items: [
              ListItem(
                leading: const GlyphIcon(AppGlyphs.info),
                title: Text(l10n.settingsVersion),
                trailing: ValueText(info == null ? '' : '${info.version} (${info.buildNumber})'),
              ),
              const UpdateCheckItem(),
              ListItem.toggle(
                leading: const GlyphIcon(AppGlyphs.autoCheckUpdate),
                title: Text(l10n.updateAuto),
                subtitle: Text(l10n.updateAutoDesc),
                value: ref.watch(updateAutoProvider),
                onChanged: (v) => unawaited(ref.read(updateAutoProvider.notifier).set(v)),
              ),
              ListItem(
                leading: const GlyphIcon(AppGlyphs.code),
                title: Text(l10n.settingsSourceCode),
                trailing: const GlyphIcon(AppGlyphs.openExternal),
                onTap: () => Dialogs.openUrl('https://github.com/wugan666/komari-app'),
              ),
              ListItem(
                leading: const GlyphIcon(AppGlyphs.computer),
                title: Text(l10n.settingsKomariProject),
                trailing: const GlyphIcon(AppGlyphs.openExternal),
                onTap: () => Dialogs.openUrl('https://github.com/komari-monitor/komari'),
              ),
              ListItem(
                leading: const GlyphIcon(AppGlyphs.star),
                title: const Text('FlClash · prism_ui'),
                trailing: const GlyphIcon(AppGlyphs.openExternal),
                onTap: () => Dialogs.openUrl('https://github.com/concord-net/FlClash'),
              ),
              ListItem(
                leading: const GlyphIcon(AppGlyphs.sparkle),
                title: const Text('Yanami'),
                trailing: const GlyphIcon(AppGlyphs.openExternal),
                onTap: () => Dialogs.openUrl('https://github.com/icylian/Yanami'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SecuritySection extends ConsumerWidget {
  const _SecuritySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final lock = ref.watch(appLockProvider);
    final notifier = ref.read(appLockProvider.notifier);
    String afterLabel(Duration d) =>
        d == Duration.zero ? l10n.securityLockImmediately : l10n.securityLockMinutes(d.inMinutes);
    return generateSection(
      title: l10n.securityTitle,
      footer: l10n.securityFooter,
      items: [
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.lock),
          title: Text(l10n.securityAppLock),
          subtitle: Text(l10n.securityAppLockDesc),
          value: lock.enabled,
          onChanged: (v) async {
            final result = await notifier.setEnabled(v, reason: l10n.securityEnableReason);
            if (result == AppLockResult.unavailable) Dialogs.error(l10n.securityUnavailable);
          },
        ),
        if (lock.enabled)
          ListItem<Duration>.options(
            leading: const GlyphIcon(AppGlyphs.clock),
            title: Text(l10n.securityLockAfter),
            options: AppLockSettings.choices,
            value: AppLockSettings.choices.contains(lock.after) ? lock.after : Duration.zero,
            textBuilder: afterLabel,
            onChanged: (v) => unawaited(notifier.setAfter(v)),
          ),
      ],
    );
  }
}

class _AndroidNotifySection extends ConsumerWidget {
  const _AndroidNotifySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final instance = ref.watch(instancesProvider.select((s) => s.selected));
    final types = ref.watch(notifyTypesProvider);
    final typesNotifier = ref.read(notifyTypesProvider.notifier);
    final enabled = instance?.notify ?? false;
    return generateSection(
      title: l10n.settingsNotifications,
      footer: l10n.settingsNotifyAndroidFooter,
      items: [
        if (instance != null)
          ListItem.toggle(
            leading: const GlyphIcon(AppGlyphs.status),
            title: Text(l10n.settingsNotifyEnabled),
            subtitle: Text(instance.displayName),
            value: enabled,
            onChanged: (v) async {
              if (v) await BackgroundService.ensurePermission();
              await ref.read(instancesProvider.notifier).update(instance.copyWith(notify: v));
              // 电池优化会推迟甚至停掉后台检查：开通知时顺便请求放行
              if (v && !await BackgroundRunning.isUnrestricted()) {
                final ok = await Dialogs.confirm(
                  title: l10n.batteryPromptTitle,
                  message: l10n.batteryPromptMessage,
                  confirmText: l10n.batteryPromptAction,
                );
                if (ok) await BackgroundRunning.requestUnrestricted();
              }
            },
          ),
        if (enabled) const _NotifyPermissionItem(),
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.wifiOff),
          title: Text(l10n.settingsNotifyOffline),
          value: types.offline,
          onChanged: (v) => typesNotifier.update(types.copyWith(offline: v)),
        ),
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.clock),
          title: Text(l10n.settingsNotifyExpiry),
          value: types.expiry,
          onChanged: (v) => typesNotifier.update(types.copyWith(expiry: v)),
        ),
        ListItem.toggle(
          leading: const GlyphIcon(AppGlyphs.dataUsage),
          title: Text(l10n.settingsNotifyTraffic),
          value: types.traffic,
          onChanged: (v) => typesNotifier.update(types.copyWith(traffic: v)),
        ),
        const _BackgroundRunningItem(),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.power),
          title: Text(l10n.autostartTitle),
          subtitle: Text(l10n.autostartHint),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: () => unawaited(BackgroundRunning.openAutostartSettings()),
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.refresh),
          title: Text(l10n.settingsNotifyCheckNow),
          onTap: () => unawaited(BackgroundService.runNow()),
        ),
      ],
    );
  }
}

/// Shown only while Android blocks the app's notifications, which drops
/// every alert silently; rechecked on return from the system settings.
class _NotifyPermissionItem extends StatefulWidget {
  const _NotifyPermissionItem();

  @override
  State<_NotifyPermissionItem> createState() => _NotifyPermissionItemState();
}

class _NotifyPermissionItemState extends State<_NotifyPermissionItem> with WidgetsBindingObserver {
  bool? _enabled;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final value = await BackgroundService.notificationsEnabled();
    if (mounted && value != _enabled) setState(() => _enabled = value);
  }

  Future<void> _allow() async {
    await BackgroundService.requestPermission();
    await _refresh();
    // Denied before: Android shows no prompt again, only its settings can.
    if (_enabled == false) await BackgroundRunning.openNotificationSettings();
  }

  @override
  Widget build(BuildContext context) {
    if (_enabled != false) return const SizedBox.shrink();
    final l10n = context.l10n;
    return ListItem(
      leading: GlyphIcon(AppGlyphs.warning, color: context.colorScheme.error),
      title: Text(l10n.settingsNotifyBlocked),
      trailing: Text(l10n.settingsNotifyAllow, style: TextStyle(color: context.colorScheme.primary)),
      onTap: () => unawaited(_allow()),
    );
  }
}

/// 电池优化状态；从系统设置回来时刷新
class _BackgroundRunningItem extends StatefulWidget {
  const _BackgroundRunningItem();

  @override
  State<_BackgroundRunningItem> createState() => _BackgroundRunningItemState();
}

class _BackgroundRunningItemState extends State<_BackgroundRunningItem> with WidgetsBindingObserver {
  bool? _unrestricted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final value = await BackgroundRunning.isUnrestricted();
    if (mounted && value != _unrestricted) setState(() => _unrestricted = value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final unrestricted = _unrestricted;
    return ListItem(
      leading: const GlyphIcon(AppGlyphs.bolt),
      title: Text(l10n.batteryTitle),
      subtitle: unrestricted == null ? null : Text(unrestricted ? l10n.batteryAllowed : l10n.batteryRestricted),
      trailing: unrestricted == null
          ? null
          : GlyphIcon(
              unrestricted ? AppGlyphs.checkCircle : AppGlyphs.warning,
              color: unrestricted ? null : context.colorScheme.error,
            ),
      onTap: unrestricted == false ? () => unawaited(BackgroundRunning.requestUnrestricted()) : null,
    );
  }
}

class _IosPushSection extends ConsumerStatefulWidget {
  const _IosPushSection();

  @override
  ConsumerState<_IosPushSection> createState() => _IosPushSectionState();
}

class _IosPushSectionState extends ConsumerState<_IosPushSection> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      Dialogs.error(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final client = ref.watch(clientProvider);
    final isAdmin = client?.isAdmin ?? false;
    return generateSection(
      title: l10n.settingsPushIos,
      footer: l10n.settingsPushIosFooter,
      items: [
        if (isAdmin)
          ListItem(
            leading: const GlyphIcon(AppGlyphs.verified),
            title: Text(l10n.settingsPushRegister),
            trailing: _busy ? const ActivityIndicator(size: 16) : null,
            onTap: _busy
                ? null
                : () => _run(() async {
                    final ok = await PushService.register(client!);
                    if (!context.mounted) return;
                    ok ? Dialogs.success(l10n.settingsPushRegistered) : Dialogs.error(l10n.settingsPushUnavailable);
                  }),
          ),
        if (isAdmin)
          ListItem(
            leading: const GlyphIcon(AppGlyphs.send),
            title: Text(l10n.settingsPushTest),
            onTap: _busy
                ? null
                : () => _run(() async {
                    final (ok, failed) = await PushService.test(client!);
                    if (!context.mounted) return;
                    Dialogs.banner(l10n.settingsPushResult(ok, failed));
                  }),
          ),
      ],
    );
  }
}
