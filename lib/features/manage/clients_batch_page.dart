import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/node.dart';
import '../../state/instances.dart';
import '../../widgets/dialogs.dart';
import 'agent_versions.dart';
import 'manage_widgets.dart';

/// Several clients at once, as the web's servers table with its checkboxes:
/// hide or show them, move them to a group, turn their offline alerts on or
/// off, upgrade their agents. The clients page reloads when it closes.
class ClientsBatchPage extends ConsumerStatefulWidget {
  const ClientsBatchPage({super.key, required this.clients, required this.online, required this.fleet});

  final List<Node> clients;
  final Set<String> online;
  final AgentFleet fleet;

  @override
  ConsumerState<ClientsBatchPage> createState() => _ClientsBatchPageState();
}

class _ClientsBatchPageState extends ConsumerState<ClientsBatchPage> {
  final _selected = <String>{};
  String _query = '';
  bool _working = false;

  List<Node> get _visible {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return widget.clients;
    return widget.clients
        .where((n) => [n.displayName, n.region, n.group, n.tags, n.uuid].any((s) => s.toLowerCase().contains(query)))
        .toList();
  }

  List<Node> get _chosen => [
    for (final n in widget.clients)
      if (_selected.contains(n.uuid)) n,
  ];

  /// Runs [one] for each chosen client in turn, then closes, or says how many
  /// failed.
  Future<void> _each(String done, Future<void> Function(Node node) one, {List<Node>? only}) async {
    final targets = only ?? _chosen;
    if (targets.isEmpty) return;
    setState(() => _working = true);
    var failed = 0;
    Object? lastError;
    for (final node in targets) {
      try {
        await one(node);
      } catch (e) {
        failed++;
        lastError = e;
      }
    }
    if (!mounted) return;
    setState(() => _working = false);
    final l10n = context.l10n;
    if (failed == 0) {
      Dialogs.success(done);
      Navigator.of(context).pop(true);
    } else {
      Dialogs.banner(l10n.batchFailed(failed, targets.length, '$lastError'), level: BannerLevel.error);
    }
  }

  Future<void> _edit(Map<String, dynamic> fields, String done) async {
    final client = ref.read(clientProvider);
    if (client == null) return;
    await _each(done, (node) => client.call('admin:editClient', {'uuid': node.uuid, ...fields}));
  }

  Future<void> _setGroup() async {
    final l10n = context.l10n;
    final group = await Dialogs.input(
      title: l10n.batchSetGroup,
      label: l10n.manageFieldGroup,
      hint: l10n.batchGroupHint,
    );
    if (group == null || !mounted) return;
    await _edit({'group': group.trim()}, l10n.batchDone(_selected.length));
  }

  Future<void> _alerts(bool enable) async {
    final l10n = context.l10n;
    final client = ref.read(clientProvider);
    if (client == null || _selected.isEmpty) return;
    final uuids = [for (final n in _chosen) n.uuid];
    setState(() => _working = true);
    try {
      await client.call(enable ? 'admin:enableOfflineNotification' : 'admin:disableOfflineNotification', {
        'uuids': uuids,
      });
      if (!mounted) return;
      Dialogs.success(l10n.batchDone(uuids.length));
      Navigator.of(context).pop(true);
    } catch (e) {
      Dialogs.error(e);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _upgrade() async {
    final l10n = context.l10n;
    final client = ref.read(clientProvider);
    if (client == null) return;
    final fleet = widget.fleet;
    final ready = [
      for (final n in _chosen)
        if (widget.online.contains(n.uuid) && fleet.canUpgrade(n.version ?? '')) n,
    ];
    if (ready.isEmpty) {
      Dialogs.banner(l10n.batchNothingToUpgrade);
      return;
    }
    final ok = await Dialogs.confirm(
      title: l10n.fleetUpgrade,
      message: l10n.batchUpgradeMessage(ready.length, _selected.length - ready.length),
      confirmText: l10n.fleetUpgrade,
    );
    if (!ok) return;
    await _each(
      l10n.fleetUpgradeQueuedMany(ready.length),
      (node) =>
          client.call('admin:switchAgentVersion', {'uuid': node.uuid, 'version': fleet.hostedFor(node.version ?? '')}),
      only: ready,
    );
  }

  List<PopupMenuItem> _actions() {
    final l10n = context.l10n;
    final none = _selected.isEmpty || _working;
    final count = _selected.length;
    return [
      PopupMenuItem(
        glyph: AppGlyphs.eyeOff,
        label: l10n.batchHide,
        onPressed: none ? null : () => _edit({'hidden': true}, l10n.batchDone(count)),
      ),
      PopupMenuItem(
        glyph: AppGlyphs.eye,
        label: l10n.batchShow,
        onPressed: none ? null : () => _edit({'hidden': false}, l10n.batchDone(count)),
      ),
      PopupMenuItem(glyph: AppGlyphs.nodeGroup, label: l10n.batchSetGroup, onPressed: none ? null : _setGroup),
      PopupMenuItem(
        glyph: AppGlyphs.status,
        label: l10n.batchAlertsOn,
        section: const PopupMenuSection(),
        onPressed: none ? null : () => _alerts(true),
      ),
      PopupMenuItem(glyph: AppGlyphs.block, label: l10n.batchAlertsOff, onPressed: none ? null : () => _alerts(false)),
      PopupMenuItem(
        glyph: AppGlyphs.cloudDownload,
        label: l10n.fleetUpgrade,
        section: const PopupMenuSection(),
        onPressed: none ? null : _upgrade,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final visible = _visible;
    final allChosen = visible.isNotEmpty && visible.every((n) => _selected.contains(n.uuid));
    return PopScope(
      canPop: !_working,
      child: Scaffold(
        title: _selected.isEmpty ? l10n.batchTitle : l10n.batchSelected(_selected.length),
        isLoading: _working,
        searchState: AppBarSearchState(onSearch: (q) => setState(() => _query = q)),
        iconActions: [
          IconButtonData(
            glyph: allChosen ? AppGlyphs.deselect : AppGlyphs.selectAll,
            tooltip: allChosen ? l10n.batchSelectNone : l10n.batchSelectAll,
            onPressed: () => setState(() {
              if (allChosen) {
                _selected.removeAll(visible.map((n) => n.uuid));
              } else {
                _selected.addAll(visible.map((n) => n.uuid));
              }
            }),
          ),
        ],
        primaryAction: IconButtonData(
          glyph: AppGlyphs.more,
          tooltip: l10n.batchActions,
          onPressed: null,
          menuItems: _actions,
        ),
        body: SectionsView(
          children: [
            generateSection(
              footer: l10n.batchFooter,
              items: [
                for (final node in visible)
                  ListItem.checkbox(
                    leading: OnlineDot(online: widget.online.contains(node.uuid)),
                    title: Text(
                      [if (node.region.isNotEmpty) node.region, node.displayName].join(' '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      [
                        if (node.group.isNotEmpty) node.group,
                        if ((node.version ?? '').isNotEmpty) node.version!,
                        if (node.hidden) l10n.batchHiddenMark,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    value: _selected.contains(node.uuid),
                    onChanged: _working
                        ? null
                        : (v) => setState(() => v == true ? _selected.add(node.uuid) : _selected.remove(node.uuid)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
