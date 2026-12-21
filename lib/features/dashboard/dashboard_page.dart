import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../flclash/dashboard/dashboard.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../native/widget_summary.dart';
import '../../state/instances.dart';
import '../../state/nodes.dart';
import '../../widgets/stale_banner.dart';
import '../../widgets/status.dart';
import '../instances/instance_form_page.dart';
import '../instances/instances_page.dart';
import 'dashboard_cards.dart';

/// The overview: FlClash's editable card grid over the nodes of the panel,
/// whose name in the title switches to another panel.
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final instances = ref.watch(instancesProvider);
    listenWidgetSummary(ref);
    final (:loading, :error, :empty) = ref.watch(
      nodesProvider.select((state) => (loading: state.loading, error: state.error, empty: state.nodes.isEmpty)),
    );
    final Widget? placeholder;
    if (!empty) {
      placeholder = null;
    } else if (loading) {
      placeholder = const LoadingView();
    } else if (error != null) {
      placeholder = ErrorView(error: error, onRetry: () => ref.read(nodesProvider.notifier).refresh(forceNodes: true));
    } else {
      placeholder = EmptyView(label: l10n.dashNoNodes);
    }
    return DashboardView(
      scope: 'overview',
      cards: overviewCards,
      defaults: overviewDefaults,
      title: instances.selected?.displayName ?? l10n.navOverview,
      titleMenuItems: [
        for (final instance in instances.list)
          PopupMenuItem(
            label: instance.displayName,
            subtitle: instance.displayHost,
            checked: instance.id == instances.selectedId,
            onPressed: instance.id == instances.selectedId
                ? null
                : () => ref.read(instancesProvider.notifier).select(instance.id),
          ),
        PopupMenuItem(
          label: l10n.addInstance,
          glyph: AppGlyphs.add,
          section: const PopupMenuSection(),
          onPressed: () => pushPage(context, const InstanceFormPage()),
        ),
        PopupMenuItem(
          label: l10n.dashManagePanels,
          glyph: AppGlyphs.settings,
          onPressed: () => pushPage(context, const InstancesPage()),
        ),
      ],
      menuItems: [
        PopupMenuItem(
          label: l10n.refresh,
          glyph: AppGlyphs.refresh,
          onPressed: () => ref.read(nodesProvider.notifier).refresh(forceNodes: true),
        ),
      ],
      header: const StaleBanner(padding: EdgeInsets.only(bottom: 4)),
      placeholder: placeholder,
    );
  }
}
