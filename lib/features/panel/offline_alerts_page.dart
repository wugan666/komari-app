import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/komari_client.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/node.dart';
import '../../state/instances.dart';
import '../../state/nodes.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/status.dart';
import '../../widgets/value_text.dart';
import '../manage/manage_widgets.dart';
import 'panel_api.dart';
import 'panel_widgets.dart';

const _readScope = 'notifications:read';
const _writeScope = 'notifications:write';

/// Edits one node's offline alert (switch and grace period) in a dialog and saves it.
/// For the client edit page; [name] titles the dialog.
Future<void> editOfflineAlert(BuildContext context, KomariClient client, String uuid, {String? name}) async {
  final l10n = context.l10n;
  final api = PanelApi(client);
  final OfflineAlert current;
  try {
    current = (await api.listOfflineAlerts())[uuid] ?? OfflineAlert(client: uuid);
  } catch (e) {
    Dialogs.error(panelErrorText(l10n, e, scope: _readScope));
    return;
  }
  final next = await showOfflineAlertDialog(title: name ?? l10n.panelOfflineAlerts, initial: current);
  if (next == null) return;
  try {
    await api.editOfflineAlerts([next]);
    Dialogs.success(l10n.panelSaved);
  } catch (e) {
    Dialogs.error(panelErrorText(l10n, e, scope: _writeScope));
  }
}

/// The switch and grace period of [initial] in a dialog; null when cancelled.
/// [showEnable] false edits only the grace period (batch edits keep each node's switch).
Future<OfflineAlert?> showOfflineAlertDialog({
  required String title,
  required OfflineAlert initial,
  bool showEnable = true,
}) => Dialogs.show<OfflineAlert>(
  child: _OfflineAlertDialog(title: title, initial: initial, showEnable: showEnable),
);

class _OfflineAlertDialog extends StatefulWidget {
  const _OfflineAlertDialog({required this.title, required this.initial, required this.showEnable});

  final String title;
  final OfflineAlert initial;
  final bool showEnable;

  @override
  State<_OfflineAlertDialog> createState() => _OfflineAlertDialogState();
}

class _OfflineAlertDialogState extends State<_OfflineAlertDialog> {
  static const _presetMinutes = [1, 3, 5, 10, 30];

  late bool _enable = widget.initial.enable;
  late bool _minutes = widget.initial.gracePeriod % 60 == 0;
  late final _value = TextEditingController(
    text: '${_minutes ? widget.initial.gracePeriod ~/ 60 : widget.initial.gracePeriod}',
  );
  bool _invalid = false;

  int? get _seconds {
    final n = int.tryParse(_value.text.trim());
    if (n == null || n <= 0) return null;
    return _minutes ? n * 60 : n;
  }

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  void _setValue(int n, {required bool minutes}) {
    setState(() {
      _minutes = minutes;
      _invalid = false;
      _value.text = '$n';
    });
  }

  void _setUnit(bool minutes) {
    if (minutes == _minutes) return;
    final seconds = _seconds;
    if (seconds == null) {
      setState(() => _minutes = minutes);
    } else {
      // Whole minutes convert exactly; anything else rounds up to the next minute.
      _setValue(minutes ? (seconds + 59) ~/ 60 : seconds, minutes: minutes);
    }
  }

  void _submit() {
    final seconds = _seconds;
    if (seconds == null) {
      setState(() => _invalid = true);
    } else {
      Navigator.of(context).pop(widget.initial.copyWith(enable: _enable, gracePeriod: seconds));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final caption = AppTextStyle.footnote.of(context).copyWith(color: scheme.onSurfaceVariant);
    final current = _seconds;
    return AlertDialog(
      title: widget.title,
      hasFields: true,
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        TextButton(onPressed: _submit, child: Text(l10n.save)),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (widget.showEnable)
            Row(
              spacing: 12,
              children: [
                Expanded(child: Text(l10n.panelAlertSwitch)),
                Switch(value: _enable, onChanged: (v) => setState(() => _enable = v)),
              ],
            ),
          Text(l10n.panelGracePeriod, style: caption),
          SegmentedControl<bool>(
            segments: [(false, l10n.panelUnitSeconds), (true, l10n.panelUnitMinutes)],
            value: _minutes,
            onChanged: _setUnit,
          ),
          TextField(
            controller: _value,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: _minutes ? '3' : '180',
              suffixText: _minutes ? l10n.panelUnitMinutes : l10n.panelUnitSeconds,
              errorText: _invalid ? l10n.panelGraceInvalid : null,
            ),
            onChanged: (_) => setState(() => _invalid = false),
            onSubmitted: (_) => _submit(),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in _presetMinutes)
                TonalChip(
                  label: l10n.panelMinutes(m),
                  color: current == m * 60 ? scheme.primary : scheme.primary.opacity15,
                  foregroundColor: current == m * 60 ? scheme.onPrimary : scheme.primary,
                  onPressed: () => _setValue(m, minutes: true),
                ),
            ],
          ),
          Text(l10n.panelGraceFooter, style: caption),
        ],
      ),
    );
  }
}

/// A row with one node's offline alert that opens the editor, for embedding in a node's page.
class OfflineAlertTile extends StatefulWidget {
  const OfflineAlertTile({super.key, required this.client, required this.uuid, this.name});

  final KomariClient client;
  final String uuid;
  final String? name;

  @override
  State<OfflineAlertTile> createState() => _OfflineAlertTileState();
}

class _OfflineAlertTileState extends State<OfflineAlertTile> {
  OfflineAlert? _alert;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final alerts = await PanelApi(widget.client).listOfflineAlerts();
      if (mounted) setState(() => _alert = alerts[widget.uuid] ?? OfflineAlert(client: widget.uuid));
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _edit() async {
    final l10n = context.l10n;
    final alert = _alert;
    if (alert == null) return;
    final next = await showOfflineAlertDialog(title: widget.name ?? l10n.panelOfflineAlerts, initial: alert);
    if (next == null) return;
    try {
      await PanelApi(widget.client).editOfflineAlerts([next]);
      if (mounted) setState(() => _alert = next);
    } catch (e) {
      Dialogs.error(panelErrorText(l10n, e, scope: _writeScope));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final alert = _alert;
    final value = alert == null
        ? (_failed ? '–' : l10n.loading)
        : alert.enable
        ? l10n.panelGraceValue(panelDuration(l10n, alert.gracePeriod))
        : l10n.panelOff;
    return ListItem(
      leading: const GlyphIcon(AppGlyphs.wifiOff),
      title: Text(l10n.panelOfflineAlerts),
      trailing: ValueText(value),
      onTap: alert == null ? null : _edit,
    );
  }
}

/// Offline alerts for every node (web /admin/notification/offline): switch, grace period,
/// search, multi-select with batch on/off and grace period.
class OfflineAlertsPage extends ConsumerStatefulWidget {
  const OfflineAlertsPage({super.key});

  @override
  ConsumerState<OfflineAlertsPage> createState() => _OfflineAlertsPageState();
}

class _OfflineAlertsPageState extends ConsumerState<OfflineAlertsPage> {
  List<Node> _nodes = const [];
  Map<String, OfflineAlert> _alerts = const {};
  bool _loading = true;
  Object? _error;
  String _errorScope = _readScope;
  String _query = '';
  bool _selecting = false;
  Set<String> _selected = const {};
  final Set<String> _toggling = {};
  bool _busy = false;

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
    var scope = 'nodes:read';
    try {
      final nodes = await api.listClients();
      scope = _readScope;
      final alerts = await api.listOfflineAlerts();
      if (!mounted) return;
      setState(() {
        _nodes = nodes;
        _alerts = alerts;
        _selected = _selected.where((u) => nodes.any((n) => n.uuid == u)).toSet();
        _error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _errorScope = scope;
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  OfflineAlert _alertOf(String uuid) => _alerts[uuid] ?? OfflineAlert(client: uuid);

  List<Node> get _visible {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return _nodes;
    return _nodes
        .where((n) => [n.name ?? '', n.region, n.group, n.uuid].any((s) => s.toLowerCase().contains(query)))
        .toList();
  }

  void _apply(Iterable<OfflineAlert> alerts) =>
      setState(() => _alerts = {..._alerts, for (final a in alerts) a.client: a});

  // MARK: 单个节点

  Future<void> _toggle(Node node, bool enable) async {
    final l10n = context.l10n;
    final api = _api;
    if (api == null) return;
    final previous = _alertOf(node.uuid);
    _toggling.add(node.uuid);
    _apply([previous.copyWith(enable: enable)]);
    try {
      await api.setOfflineAlertsEnabled([node.uuid], enable);
    } catch (e) {
      if (mounted) _apply([previous]);
      Dialogs.error(panelErrorText(l10n, e, scope: _writeScope));
    } finally {
      _toggling.remove(node.uuid);
      if (mounted) setState(() {});
    }
  }

  Future<void> _edit(Node node) async {
    final l10n = context.l10n;
    final api = _api;
    if (api == null) return;
    final next = await showOfflineAlertDialog(title: node.displayName, initial: _alertOf(node.uuid));
    if (next == null) return;
    try {
      await api.editOfflineAlerts([next]);
      if (mounted) _apply([next]);
    } catch (e) {
      Dialogs.error(panelErrorText(l10n, e, scope: _writeScope));
    }
  }

  // MARK: 多选

  void _startSelecting([String? uuid]) => setState(() {
    _selecting = true;
    _selected = {?uuid};
  });

  void _stopSelecting() => setState(() {
    _selecting = false;
    _selected = const {};
  });

  void _toggleSelected(String uuid) => setState(() {
    _selected = _selected.contains(uuid) ? (_selected.toSet()..remove(uuid)) : {..._selected, uuid};
  });

  void _selectAll() {
    final visible = _visible.map((n) => n.uuid).toSet();
    setState(
      () => _selected = _selected.containsAll(visible) ? _selected.difference(visible) : {..._selected, ...visible},
    );
  }

  Future<void> _batch(Future<List<OfflineAlert>> Function(PanelApi api, List<String> uuids) action) async {
    final l10n = context.l10n;
    final api = _api;
    final uuids = [
      for (final n in _nodes)
        if (_selected.contains(n.uuid)) n.uuid,
    ];
    if (api == null || uuids.isEmpty) return;
    setState(() => _busy = true);
    try {
      final updated = await action(api, uuids);
      if (!mounted) return;
      _apply(updated);
      _stopSelecting();
      Dialogs.success(l10n.panelUpdatedCount(updated.length));
    } catch (e) {
      Dialogs.error(panelErrorText(l10n, e, scope: _writeScope));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _batchEnable(bool enable) => _batch((api, uuids) async {
    await api.setOfflineAlertsEnabled(uuids, enable);
    return [for (final u in uuids) _alertOf(u).copyWith(enable: enable)];
  });

  Future<void> _batchGrace() async {
    final l10n = context.l10n;
    final first = _nodes.firstWhere((n) => _selected.contains(n.uuid), orElse: () => _nodes.first);
    final picked = await showOfflineAlertDialog(
      title: l10n.panelBatchGraceTitle(_selected.length),
      initial: _alertOf(first.uuid),
      showEnable: false,
    );
    if (picked == null) return;
    await _batch((api, uuids) async {
      final alerts = [for (final u in uuids) _alertOf(u).copyWith(gracePeriod: picked.gracePeriod)];
      await api.editOfflineAlerts(alerts);
      return alerts;
    });
  }

  List<PopupMenuItem> _batchMenu() {
    final l10n = context.l10n;
    return [
      PopupMenuItem(glyph: AppGlyphs.toggleOn, label: l10n.panelEnableAlerts, onPressed: () => _batchEnable(true)),
      PopupMenuItem(glyph: AppGlyphs.toggle, label: l10n.panelDisableAlerts, onPressed: () => _batchEnable(false)),
      PopupMenuItem(glyph: AppGlyphs.clock, label: l10n.panelSetGrace, onPressed: _batchGrace),
    ];
  }

  // MARK: 界面

  Widget _row(Node node, Set<String> onlineSet) {
    final l10n = context.l10n;
    final alert = _alertOf(node.uuid);
    final last = alert.lastNotified;
    final leading = OnlineDot(online: onlineSet.contains(node.uuid));
    final title = Text(
      [if (node.region.isNotEmpty) node.region, node.displayName].join(' '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final subtitle = Row(
      spacing: 6,
      children: [
        if (node.group.isNotEmpty) ManageBadge(node.group),
        Flexible(
          child: PanelCaption(
            [
              alert.enable ? l10n.panelGraceValue(panelDuration(l10n, alert.gracePeriod)) : l10n.panelOff,
              if (last != null) l10n.panelLastAlert(panelRelativeTime(l10n, last)),
            ].join(' · '),
          ),
        ),
      ],
    );
    if (_selecting) {
      return SelectedDecorationListItem(
        key: ValueKey(node.uuid),
        isSelected: _selected.contains(node.uuid),
        isEditing: true,
        onSelected: () => _toggleSelected(node.uuid),
        onPressed: () => _toggleSelected(node.uuid),
        leading: leading,
        title: title,
        subtitle: subtitle,
      );
    }
    final insets = context.listInsets;
    return ContextMenuRegion(
      key: ValueKey(node.uuid),
      menuItems: [
        PopupMenuItem(glyph: AppGlyphs.edit, label: l10n.edit, onPressed: () => _edit(node)),
        PopupMenuItem(
          glyph: alert.enable ? AppGlyphs.toggle : AppGlyphs.toggleOn,
          label: alert.enable ? l10n.panelDisableAlerts : l10n.panelEnableAlerts,
          onPressed: () => _toggle(node, !alert.enable),
        ),
        PopupMenuItem(glyph: AppGlyphs.checkCircle, label: l10n.select, onPressed: () => _startSelecting(node.uuid)),
      ],
      child: DecorationListItem(
        contentPadding: EdgeInsetsDirectional.only(start: insets.leading, end: insets.trailing - Switch.edgeInset),
        leading: leading,
        title: title,
        subtitle: subtitle,
        trailing: Switch(
          value: alert.enable,
          onChanged: _toggling.contains(node.uuid) || _busy ? null : (v) => _toggle(node, v),
        ),
        onPressed: () => _edit(node),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref.listen(clientProvider, (_, _) => _load());
    final isAdmin = ref.watch(clientProvider.select((c) => c?.isAdmin ?? false));
    // 只在在线集合变化时重建
    final onlineKey = ref.watch(
      nodesProvider.select(
        (s) => (s.status.entries.where((e) => e.value.online).map((e) => e.key).toList()..sort()).join(','),
      ),
    );
    final onlineSet = onlineKey.split(',').toSet();
    final visible = _visible;
    final searching = _query.trim().isNotEmpty;
    Widget body;
    if (!isAdmin) {
      body = EmptyView(label: l10n.permissionDenied, illustration: NullStatusIllustration.permission);
    } else if (_nodes.isEmpty && _loading) {
      body = const LoadingView();
    } else if (_nodes.isEmpty && _error != null) {
      body = panelErrorView(context, _error!, scope: _errorScope, onRetry: _load);
    } else if (_nodes.isEmpty) {
      body = EmptyView(label: l10n.panelNoClients);
    } else if (visible.isEmpty) {
      body = EmptyView(label: l10n.noSearchResults);
    } else {
      final on = _nodes.where((n) => _alertOf(n.uuid).enable).length;
      body = PanelRefreshView(
        onRefresh: _load,
        slivers: [
          if (_error != null)
            SliverToBoxAdapter(
              child: InlineNotice(message: panelErrorText(l10n, _error!, scope: _errorScope)),
            ),
          generateSliverSection(
            items: visible,
            itemBuilder: (node) => _row(node, onlineSet),
            footer: searching ? null : l10n.panelOfflineFooter(on, _nodes.length),
            last: true,
          ),
        ],
      );
    }
    return PopGuard(
      onPop: _selecting
          ? (_) {
              _stopSelecting();
              return false;
            }
          : null,
      child: Scaffold(
        title: _selecting ? l10n.panelSelectedCount(_selected.length) : l10n.panelOfflineAlerts,
        isLoading: (_loading && _nodes.isNotEmpty) || _busy,
        searchState: AppBarSearchState(onSearch: (q) => setState(() => _query = q)),
        iconActions: _selecting || _nodes.isEmpty
            ? const []
            : [
                IconButtonData(glyph: AppGlyphs.checkCircle, tooltip: l10n.select, onPressed: _startSelecting),
                IconButtonData(glyph: AppGlyphs.refresh, tooltip: l10n.refresh, onPressed: _load),
              ],
        selectionActions: _selecting
            ? [
                IconButtonData(
                  glyph: AppGlyphs.more,
                  tooltip: l10n.panelBatchActions,
                  onPressed: null,
                  menuItems: _selected.isEmpty || _busy ? null : _batchMenu,
                ),
                IconButtonData(glyph: AppGlyphs.selectAll, tooltip: l10n.selectAll, onPressed: _selectAll),
                IconButtonData(glyph: AppGlyphs.close, tooltip: l10n.close, onPressed: _stopSelecting),
              ]
            : const [],
        body: body,
      ),
    );
  }
}
