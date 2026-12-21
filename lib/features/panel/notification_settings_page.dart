import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../state/instances.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/status.dart';
import '../../widgets/value_text.dart';
import '../manage/manage_widgets.dart';
import 'panel_api.dart';
import 'panel_widgets.dart';
import 'push_devices_page.dart';

const _readScope = 'system:read';
const _writeScope = 'system:write';

/// The panel's own notification switches (web /admin/notification/general and the channel page's
/// master switch) via admin:getSettings / admin:editSettings, plus a test message. Channel setup
/// stays on the web.
class NotificationSettingsPage extends ConsumerStatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  ConsumerState<NotificationSettingsPage> createState() => _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends ConsumerState<NotificationSettingsPage> {
  PanelSettings? _settings;
  PushSettings? _push;
  bool _loading = true;
  Object? _error;
  bool _testing = false;
  final Set<String> _saving = {};

  PanelApi? get _api {
    final client = ref.read(clientProvider);
    return client == null ? null : PanelApi(client);
  }

  @override
  void initState() {
    super.initState();
    // 首次加载放到第一帧之后（_load 会同步 setState）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
    });
  }

  Future<void> _load() async {
    final api = _api;
    if (api == null) return;
    setState(() => _loading = true);
    try {
      final settings = await api.getSettings();
      // APNs status is extra: older panels or keys without notifications:read just leave it out.
      PushSettings? push;
      try {
        push = await api.getPushSettings();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _push = push;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Applies [changes] at once and sends the keys that differ; puts them back if the save fails.
  Future<void> _save(Map<String, dynamic> changes) async {
    final api = _api;
    final before = _settings;
    if (api == null || before == null) return;
    final changed = changedSettings(before.json, changes);
    if (changed.isEmpty) return;
    setState(() {
      _settings = before.merged(changed);
      _saving.addAll(changed.keys);
    });
    try {
      await api.editSettings(changed, current: before.json);
    } catch (e) {
      if (mounted) {
        setState(() => _settings = _settings?.merged({for (final key in changed.keys) key: before.json[key]}));
        Dialogs.error(panelErrorText(context.l10n, e, scope: _writeScope));
      }
    } finally {
      if (mounted) setState(() => _saving.removeAll(changed.keys));
    }
  }

  Future<void> _test() async {
    final l10n = context.l10n;
    final api = _api;
    if (api == null) return;
    setState(() => _testing = true);
    try {
      await api.testSendMessage();
      Dialogs.success(l10n.panelTestSent);
    } catch (e) {
      Dialogs.error(panelErrorText(l10n, e, scope: _writeScope));
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  static String _percent(double value) =>
      value == value.roundToDouble() ? '${value.toInt()}%' : '${value.toStringAsFixed(1)}%';

  List<Widget> _sections(PanelSettings s) {
    final l10n = context.l10n;
    final method = s.notificationMethod.trim();
    final push = _push;
    bool busy(String key) => _saving.contains(key);
    return [
      SliverToBoxAdapter(
        child: generateSection(
          title: l10n.panelGeneral,
          footer: l10n.panelChannelFooter,
          items: [
            ListItem.toggle(
              leading: const GlyphIcon(AppGlyphs.status),
              title: Text(l10n.panelNotifyMaster),
              subtitle: Text(l10n.panelNotifyMasterDesc),
              value: s.notificationEnabled,
              onChanged: busy(PanelSettings.notificationEnabledKey)
                  ? null
                  : (v) => _save({PanelSettings.notificationEnabledKey: v}),
            ),
            ListItem(
              leading: const GlyphIcon(AppGlyphs.connections),
              title: Text(l10n.panelChannel),
              trailing: ValueText(method.isEmpty || method == 'none' ? l10n.panelChannelNone : method),
            ),
            ListItem(
              leading: const GlyphIcon(AppGlyphs.send),
              title: Text(l10n.panelSendTest),
              trailing: _testing ? const ActivityIndicator(size: 16) : null,
              onTap: _testing ? null : _test,
            ),
          ],
        ),
      ),
      SliverToBoxAdapter(
        child: generateSection(
          title: l10n.panelExpireTitle,
          items: [
            ListItem.toggle(
              leading: const GlyphIcon(AppGlyphs.clock),
              title: Text(l10n.panelExpireEnabled),
              value: s.expireEnabled,
              onChanged: busy(PanelSettings.expireEnabledKey)
                  ? null
                  : (v) => _save({PanelSettings.expireEnabledKey: v}),
            ),
            ListItem.input(
              leading: const GlyphIcon(AppGlyphs.target),
              title: Text(l10n.panelExpireLeadDays),
              trailing: ValueText(l10n.panelDays(s.expireLeadDays)),
              dialogTitle: l10n.panelExpireLeadDays,
              value: '${s.expireLeadDays}',
              keyboardType: TextInputType.number,
              validator: (v) => (int.tryParse(v?.trim() ?? '') ?? -1) < 0 ? l10n.panelDaysInvalid : null,
              onChanged: (v) {
                final days = int.tryParse(v?.trim() ?? '');
                if (days != null && days >= 0) _save({PanelSettings.expireLeadDaysKey: days});
              },
            ),
          ],
        ),
      ),
      SliverToBoxAdapter(
        child: generateSection(
          title: l10n.panelOtherAlerts,
          footer: l10n.panelTrafficFooter,
          items: [
            ListItem.toggle(
              leading: const GlyphIcon(AppGlyphs.account),
              title: Text(l10n.panelLoginNotify),
              subtitle: Text(l10n.panelLoginNotifyDesc),
              value: s.loginNotification,
              onChanged: busy(PanelSettings.loginNotificationKey)
                  ? null
                  : (v) => _save({PanelSettings.loginNotificationKey: v}),
            ),
            ListItem.input(
              leading: const GlyphIcon(AppGlyphs.dataUsage),
              title: Text(l10n.panelTrafficThreshold),
              trailing: ValueText(_percent(s.trafficLimitPercentage)),
              dialogTitle: l10n.panelTrafficThreshold,
              value: _percent(s.trafficLimitPercentage).replaceAll('%', ''),
              suffixText: '%',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                final n = double.tryParse(v?.trim() ?? '');
                return n == null || n < 0 || n > 100 ? l10n.panelPercentInvalid : null;
              },
              onChanged: (v) {
                final n = double.tryParse(v?.trim() ?? '');
                if (n != null && n >= 0 && n <= 100) _save({PanelSettings.trafficLimitPercentageKey: n});
              },
            ),
          ],
        ),
      ),
      SliverToBoxAdapter(
        child: generateSection(
          last: true,
          items: [
            ListItem.open(
              leading: const GlyphIcon(AppGlyphs.devices),
              title: Text(l10n.panelPushDevices),
              subtitle: push == null
                  ? null
                  : Text(
                      '${l10n.panelPushStatus} · ${push.enabled ? l10n.panelOn : l10n.panelOff} · ${push.deviceCount}',
                    ),
              widget: const PushDevicesPage(),
            ),
          ],
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref.listen(clientProvider, (_, _) => _load());
    final isAdmin = ref.watch(clientProvider.select((c) => c?.isAdmin ?? false));
    final settings = _settings;
    Widget body;
    if (!isAdmin) {
      body = EmptyView(label: l10n.permissionDenied, illustration: NullStatusIllustration.permission);
    } else if (settings == null && _loading) {
      body = const LoadingView();
    } else if (settings == null) {
      body = panelErrorView(context, _error ?? l10n.noData, scope: _readScope, onRetry: _load);
    } else {
      body = PanelRefreshView(
        onRefresh: _load,
        slivers: [
          if (_error != null)
            SliverToBoxAdapter(
              child: InlineNotice(message: panelErrorText(l10n, _error!, scope: _readScope)),
            ),
          ..._sections(settings),
        ],
      );
    }
    return Scaffold(
      title: l10n.panelNotifications,
      isLoading: _loading && settings != null,
      iconActions: [IconButtonData(glyph: AppGlyphs.refresh, tooltip: l10n.refresh, onPressed: _load)],
      body: body,
    );
  }
}
