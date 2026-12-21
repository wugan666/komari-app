import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/dashboard/dashboard_page.dart';
import '../features/manage/manage_page.dart';
import '../features/nodes/nodes_page.dart';
import '../features/settings/settings_page.dart';
import '../flclash/ui/ui.dart';
import '../l10n/l10n.dart';
import '../native/native_bridge.dart';
import '../state/instances.dart';
import '../state/nodes.dart';

/// 主界面：手机底部悬浮导航（NavigationDock），平板 / 横屏左侧边栏。
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref.listen(nodesProvider, (_, next) {
      final instance = ref.read(instancesProvider).selected;
      if (instance != null && next.nodes.isNotEmpty) {
        NativeBridge.updateSummary(instance, next.nodes, next.status, throttle: true);
      }
    });
    final isAdmin = ref.watch(instancesProvider.select((s) => s.selected?.isAdmin ?? false));
    final items = <(Glyph, String, Widget)>[
      (AppGlyphs.dashboard, l10n.navOverview, const DashboardPage()),
      (AppGlyphs.computer, l10n.navNodes, const NodesPage()),
      if (isAdmin) (AppGlyphs.tools, l10n.navManage, const ManagePage()),
      (AppGlyphs.settings, l10n.navSettings, const SettingsPage()),
    ];
    final index = _index.clamp(0, items.length - 1);
    final body = IndexedStack(index: index, children: [for (final item in items) item.$3]);
    final isMobile = ViewScope.isMobileOf(context);
    if (!isMobile) {
      return Surface(
        color: SurfaceLevel.page.colorOf(context.colorScheme),
        child: Row(
          children: [
            NavigationSidebar(
              destinations: [for (final item in items) SidebarDestination(glyph: item.$1, label: item.$2)],
              selectedIndex: index,
              expanded: true,
              onSelected: (i) => setState(() => _index = i),
            ),
            Expanded(child: body),
          ],
        ),
      );
    }
    // 与 FlClash lib/pages/home.dart 相同：浮动底栏，内容区让出底栏的高度
    return Surface(
      color: SurfaceLevel.page.colorOf(context.colorScheme),
      child: Stack(
        children: [
          Positioned.fill(
            child: BottomInsetScope(
              inset: NavigationDock.insetOf(context),
              child: MediaQuery.removePadding(
                context: context,
                removeBottom: true,
                removeLeft: true,
                removeRight: true,
                child: body,
              ),
            ),
          ),
          PositionedDirectional(
            start: 0,
            end: 0,
            bottom: 0,
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              removeLeft: true,
              removeRight: true,
              child: NavigationDock(
                destinations: [for (final item in items) NavigationDockDestination(glyph: item.$1, label: item.$2)],
                selectedIndex: index,
                onSelected: (i) => setState(() => _index = i),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
