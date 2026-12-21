import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../state/instances.dart';
import '../../util/format.dart';
import '../../util/json.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/status.dart';
import '../../widgets/value_text.dart';
import '../manage/manage_widgets.dart';
import 'panel_api.dart';
import 'panel_widgets.dart';

const _readScope = 'notifications:read';
const _writeScope = 'notifications:write';

/// This iPhone's APNs token, read from the komari/push channel as lib/native/push.dart does; null elsewhere.
Future<String?> _currentPushToken() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return null;
  try {
    final token = asString(asMap(await const MethodChannel('komari/push').invokeMethod('state'))['token']);
    return token == null || token.isEmpty ? null : token.toLowerCase();
  } catch (_) {
    return null;
  }
}

/// iOS devices registered for APNs push (web /admin/notification/push): list, test, remove.
class PushDevicesPage extends ConsumerStatefulWidget {
  const PushDevicesPage({super.key});

  @override
  ConsumerState<PushDevicesPage> createState() => _PushDevicesPageState();
}

class _PushDevicesPageState extends ConsumerState<PushDevicesPage> {
  List<PushDevice> _devices = const [];
  PushSettings? _settings;
  String? _currentToken;
  bool _loaded = false;
  bool _loading = true;
  bool _testing = false;
  Object? _error;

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
      final devices = await api.listPushDevices();
      PushSettings? settings;
      try {
        settings = await api.getPushSettings();
      } catch (_) {}
      final token = await _currentPushToken();
      if (!mounted) return;
      setState(() {
        _devices = devices;
        _settings = settings;
        _currentToken = token;
        _loaded = true;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _isCurrent(PushDevice d) => _currentToken != null && d.token.toLowerCase() == _currentToken;

  String _name(PushDevice d) => d.name.isEmpty ? 'iOS' : d.name;

  Future<void> _test([PushDevice? device]) async {
    final l10n = context.l10n;
    final api = _api;
    if (api == null) return;
    setState(() => _testing = true);
    try {
      final results = await api.testPush(token: device?.token);
      final ok = results.where((r) => r.ok).length;
      final failed = [
        for (final r in results.where((r) => !r.ok))
          l10n.panelPushFailedItem(r.name.isEmpty ? r.token : r.name, r.reason.isEmpty ? '${r.status}' : r.reason),
      ];
      final summary = l10n.panelPushResult(ok, results.length);
      if (failed.isEmpty) {
        Dialogs.success(summary);
      } else {
        Dialogs.banner([summary, ...failed].join('\n'), level: BannerLevel.warning);
      }
      // APNs drops tokens it no longer knows; the panel deletes those devices.
      if (results.any((r) => r.removed)) unawaited(_load());
    } catch (e) {
      Dialogs.error(panelErrorText(l10n, e, scope: _writeScope));
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _remove(PushDevice device) async {
    final l10n = context.l10n;
    final api = _api;
    if (api == null) return;
    final ok = await Dialogs.confirm(
      title: l10n.panelPushRemoveTitle,
      message: l10n.panelPushRemoveMessage(_name(device)),
      confirmText: l10n.panelPushRemove,
      destructive: true,
    );
    if (!ok) return;
    try {
      await api.unregisterPushDevice(device.token);
      if (!mounted) return;
      setState(() => _devices = _devices.where((d) => d.token != device.token).toList());
      Dialogs.success(l10n.panelPushRemoved);
    } catch (e) {
      Dialogs.error(panelErrorText(l10n, e, scope: _writeScope));
    }
  }

  List<PopupMenuItem> _menu(PushDevice device) {
    final l10n = context.l10n;
    final enabled = device.actionable && !_testing;
    return [
      PopupMenuItem(glyph: AppGlyphs.send, label: l10n.panelPushTest, onPressed: enabled ? () => _test(device) : null),
      PopupMenuItem(
        glyph: AppGlyphs.delete,
        label: l10n.panelPushRemove,
        danger: true,
        section: const PopupMenuSection(),
        onPressed: device.actionable ? () => _remove(device) : null,
      ),
    ];
  }

  Widget _row(PushDevice device) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    return ContextMenuRegion(
      key: ValueKey(device.token),
      menuItems: _menu(device),
      child: DecorationListItem(
        leading: const GlyphIcon(AppGlyphs.devices),
        useItemIcon: true,
        title: Row(
          spacing: 6,
          children: [
            Flexible(child: Text(_name(device), maxLines: 1, overflow: TextOverflow.ellipsis)),
            if (_isCurrent(device)) ManageBadge(l10n.panelPushThisDevice, color: scheme.success),
            if (device.isDevelopment) ManageBadge(l10n.panelPushEnvDev, color: scheme.warning),
          ],
        ),
        subtitle: PanelCaption(
          [
            l10n.panelPushLastSeen(panelRelativeTime(l10n, device.lastSeenAt)),
            if (device.createdAt != null) l10n.panelPushRegistered(Format.date(device.createdAt)),
            if (device.actionable) device.shortToken,
          ].join(' · '),
        ),
        trailing: PopupAnchor(
          targetBuilder: (open) => MinIconButtonTheme(
            child: IconButton(tooltip: l10n.more, icon: const GlyphIcon(AppGlyphs.moreCircle), onPressed: open),
          ),
          popupBuilder: (_) => PopupMenu(items: _menu(device)),
        ),
        onPressed: device.actionable && !_testing ? () => _test(device) : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref.listen(clientProvider, (_, _) => _load());
    final isAdmin = ref.watch(clientProvider.select((c) => c?.isAdmin ?? false));
    final settings = _settings;
    final masked = _devices.any((d) => !d.actionable);
    Widget body;
    if (!isAdmin) {
      body = EmptyView(label: l10n.permissionDenied, illustration: NullStatusIllustration.permission);
    } else if (!_loaded && _loading) {
      body = const LoadingView();
    } else if (!_loaded) {
      body = panelErrorView(context, _error ?? l10n.noData, scope: _readScope, onRetry: _load);
    } else {
      body = PanelRefreshView(
        onRefresh: _load,
        slivers: [
          if (_error != null)
            SliverToBoxAdapter(
              child: InlineNotice(message: panelErrorText(l10n, _error!, scope: _readScope)),
            ),
          SliverToBoxAdapter(
            child: generateSection(
              footer: l10n.panelPushFooter,
              items: [
                ListItem(
                  leading: const GlyphIcon(AppGlyphs.verified),
                  title: Text(l10n.panelPushStatus),
                  trailing: ValueText(settings == null ? '–' : (settings.enabled ? l10n.panelOn : l10n.panelOff)),
                ),
              ],
            ),
          ),
          if (_devices.isEmpty)
            SliverToBoxAdapter(
              child: generateSection(title: l10n.panelPushDevices, items: [CaptionRow(l10n.panelPushEmpty)]),
            )
          else
            generateSliverSection(
              title: l10n.panelPushDevices,
              items: _devices,
              itemBuilder: _row,
              footer: masked ? l10n.panelRedactedFooter : null,
              last: true,
            ),
        ],
      );
    }
    return Scaffold(
      title: l10n.panelPushDevices,
      isLoading: (_loading && _loaded) || _testing,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.send,
          tooltip: l10n.panelPushTestAll,
          onPressed: _testing || !_devices.any((d) => d.actionable) ? null : _test,
        ),
        IconButtonData(glyph: AppGlyphs.refresh, tooltip: l10n.refresh, onPressed: _load),
      ],
      body: body,
    );
  }
}
