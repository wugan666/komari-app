import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/node.dart';
import '../../state/nodes.dart';
import '../../widgets/status.dart';
import 'manage_widgets.dart';

/// 先选一个节点，再进入对应的工具页（终端、文件、流量、回程）。
class NodePickerPage extends ConsumerStatefulWidget {
  const NodePickerPage({super.key, required this.title, required this.builder});

  final String title;
  final Widget Function(Node node) builder;

  @override
  ConsumerState<NodePickerPage> createState() => _NodePickerPageState();
}

class _NodePickerPageState extends ConsumerState<NodePickerPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(nodesProvider);
    final query = _query.trim().toLowerCase();
    final list = [...state.nodes]..sort((a, b) {
        final oa = state.isOnline(a.uuid) ? 0 : 1;
        final ob = state.isOnline(b.uuid) ? 0 : 1;
        return oa != ob ? oa - ob : a.weight.compareTo(b.weight);
      });
    final filtered = query.isEmpty
        ? list
        : list
            .where((n) => [n.displayName, n.region, n.group, n.uuid].any((s) => s.toLowerCase().contains(query)))
            .toList();
    Widget body;
    if (state.nodes.isEmpty && state.loading) {
      body = const LoadingView();
    } else if (filtered.isEmpty) {
      body = EmptyView(label: query.isEmpty ? l10n.noData : l10n.noSearchResults);
    } else {
      body = SectionsView(children: [
        generateSection(items: [
          for (final node in filtered)
            ListItem(
              leading: OnlineDot(online: state.isOnline(node.uuid)),
              title: Text(
                [if (node.region.isNotEmpty) node.region, node.displayName].join(' '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: node.group.isEmpty ? null : Text(node.group),
              trailing: const GlyphIcon(AppGlyphs.chevronForward),
              onTap: () => pushPage(context, widget.builder(node)),
            ),
        ]),
      ]);
    }
    return Scaffold(
      title: widget.title,
      searchState: AppBarSearchState(onSearch: (q) => setState(() => _query = q)),
      body: body,
    );
  }
}
