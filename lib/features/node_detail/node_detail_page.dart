import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../flclash/dashboard/dashboard.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/node.dart';
import '../../state/instances.dart';
import '../../state/nodes.dart';
import '../../widgets/status.dart';
import '../dashboard/speed_history.dart';
import '../files/files_page.dart';
import '../nodes/node_widgets.dart';
import '../return_route/return_route_page.dart';
import '../ssh/ssh_terminal_page.dart';
import '../terminal/terminal_page.dart';
import '../traffic/traffic_page.dart';
import 'detail_cards.dart';
import 'node_metrics.dart';

/// One node: its usage, live figures and history as FlClash's editable
/// card grid, with the node's tools in the bar for an admin.
class NodeDetailPage extends ConsumerStatefulWidget {
  const NodeDetailPage({super.key, required this.uuid});

  final String uuid;

  @override
  ConsumerState<NodeDetailPage> createState() => _NodeDetailPageState();
}

class _NodeDetailPageState extends ConsumerState<NodeDetailPage> {
  NodeMetrics? _metrics;
  final _speed = ValueNotifier(const SpeedHistory());
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    final client = ref.read(clientProvider);
    if (client != null) {
      _metrics = NodeMetrics(client: client, uuid: widget.uuid)..start();
      _lifecycle = AppLifecycleListener(
        onResume: () => _metrics?.start(),
        onHide: () => _metrics?.stop(),
        onPause: () => _metrics?.stop(),
      );
    }
    final now = ref.read(nodesProvider);
    if (now.updatedAt != null) _sample(now);
    ref.listenManual(nodesProvider, (previous, next) {
      final at = next.updatedAt;
      if (at != null && at != previous?.updatedAt) _sample(next);
    });
  }

  void _sample(NodesState state) {
    final status = state.statusOf(widget.uuid);
    _speed.value = _speed.value.add(status?.netOut ?? 0, status?.netIn ?? 0);
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _metrics?.dispose();
    _speed.dispose();
    super.dispose();
  }

  List<IconButtonData> _tools(BuildContext context, Node node) {
    final l10n = context.l10n;
    return [
      IconButtonData(
        glyph: AppGlyphs.code,
        tooltip: l10n.detailTerminal,
        onPressed: () => pushPage(context, TerminalPage(node: node)),
      ),
      IconButtonData(
        glyph: AppGlyphs.importFile,
        tooltip: l10n.detailFiles,
        onPressed: () => pushPage(context, FilesPage(node: node)),
      ),
    ];
  }

  List<PopupMenuItem> _menu(BuildContext context, Node node, bool admin) {
    final l10n = context.l10n;
    final ip = node.ipv4 ?? node.ipv6;
    return [
      if (admin) ...[
        if (ip != null && ip.isNotEmpty)
          PopupMenuItem(
            label: l10n.sshConnectNode,
            glyph: AppGlyphs.link,
            onPressed: () => pushPage(context, SshTerminalPage(initialInput: 'ssh root@$ip')),
          ),
        PopupMenuItem(
          label: l10n.detailTraffic,
          glyph: AppGlyphs.dataUsage,
          onPressed: () => pushPage(context, TrafficPage(node: node)),
        ),
        PopupMenuItem(
          label: l10n.detailReturnRoute,
          glyph: AppGlyphs.radar,
          onPressed: () => pushPage(context, ReturnRoutePage(node: node)),
        ),
      ],
      PopupMenuItem(
        label: l10n.refresh,
        glyph: AppGlyphs.refresh,
        section: admin ? const PopupMenuSection() : null,
        onPressed: () {
          _metrics?.load();
          ref.read(nodesProvider.notifier).refresh(forceNodes: true);
        },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final node = ref.watch(
      nodesProvider.select((state) => state.node(widget.uuid)),
    );
    final loading = ref.watch(
      nodesProvider.select((state) => state.nodes.isEmpty && state.loading),
    );
    final metrics = _metrics;
    if (node == null || metrics == null) {
      return Scaffold(
        title: '',
        body: loading
            ? const LoadingView()
            : EmptyView(label: l10n.detailNotFound),
      );
    }
    final admin = ref.watch(clientProvider)?.isAdmin ?? false;
    return NodeDetailScope(
      uuid: widget.uuid,
      metrics: metrics,
      speed: _speed,
      child: ListenableBuilder(
        listenable: metrics,
        builder: (context, _) => DashboardView(
          scope: 'node',
          cards: nodeDetailCards,
          defaults: nodeDetailDefaults,
          title: node.displayName,
          isLoading: metrics.loading,
          iconActions: admin ? _tools(context, node) : const [],
          menuItems: _menu(context, node, admin),
          header: _Header(node: node, metrics: metrics),
        ),
      ),
    );
  }
}

/// Who the node is, then the range its history covers.
class _Header extends ConsumerWidget {
  const _Header({required this.node, required this.metrics});

  final Node node;
  final NodeMetrics metrics;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(
      nodesProvider.select((state) => state.isOnline(node.uuid)),
    );
    final system = [
      ?node.os,
      ?node.arch,
    ].where((part) => part.isNotEmpty).join(' · ');
    final tags = NodeTag.of(node);
    final days = node.daysLeft;
    final error = metrics.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          spacing: 12,
          children: [
            RegionFlag(node.region, size: 34),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Row(
                    spacing: 6,
                    children: [
                      OnlineDot(online: online, size: 9),
                      Flexible(
                        child: Text(
                          node.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.title3.of(
                            context,
                            emphasized: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (system.isNotEmpty)
                    Text(
                      system,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DashboardText.label(context),
                    ),
                ],
              ),
            ),
            if (days != null) ExpiryChip(daysLeft: days),
          ],
        ),
        if (tags.isNotEmpty)
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [for (final tag in tags) NodeTagChip(tag)],
          ),
        SegmentedControl(
          segments: metricRangeSegments(context),
          value: metrics.range,
          onChanged: (range) => metrics.range = range,
        ),
        if (error != null)
          DashboardBlock(
            radius: DashboardCorner.badge,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              spacing: 8,
              children: [
                GlyphIcon(
                  AppGlyphs.warning,
                  size: 16,
                  color: DashboardColors.of(context).error,
                ),
                Expanded(
                  child: Text(
                    error,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: DashboardText.label(context),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
