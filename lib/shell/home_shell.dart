import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/dashboard/dashboard_page.dart';
import '../features/manage/manage_page.dart';
import '../features/nodes/nodes_page.dart';
import '../features/settings/settings_page.dart';
import '../features/settings/update_dialog.dart';
import '../flclash/ui/ui.dart';
import '../l10n/l10n.dart';
import '../native/native_bridge.dart';
import '../state/instances.dart';
import '../state/nodes.dart';
import '../state/update_check.dart';

/// 主界面：手机底部悬浮导航（NavigationDock），平板 / 横屏左侧边栏。
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    // 启动稳定后再查新版本，不和首屏加载抢网络；调试和测试时不查
    if (!kDebugMode) {
      Future<void>.delayed(const Duration(seconds: 3), () {
        if (mounted) unawaited(checkForUpdateOnLaunch(ref.read(updateCheckerProvider)));
      });
    }
  }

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
    // As FlClash hosts its tabs: one off screen stops its animations and its
    // focus, so it neither asks for frames nor takes keys meant for the tab
    // in view.
    final body = IndexedStack(
      index: index,
      children: [
        for (final (i, item) in items.indexed)
          PageActivityScope(
            // Keeps each page's state when the manage tab comes or goes.
            key: ValueKey(item.$3.runtimeType),
            isActive: i == index,
            child: TickerMode(
              enabled: i == index,
              child: ExcludeFocus(
                excluding: i != index,
                child: _OffScreen(hidden: i != index, child: item.$3),
              ),
            ),
          ),
      ],
    );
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

/// A tab off screen measures as nowhere, as a page kept alive off screen in
/// FlClash's page view does. Prism lifts the bar items of every page under a
/// pushed route into the overlay, and lifts none that rest nowhere; a hidden
/// tab's would otherwise show over the tab in view, and stay there while its
/// paused tickers hold their motion still.
class _OffScreen extends SingleChildRenderObjectWidget {
  const _OffScreen({required this.hidden, super.child});

  final bool hidden;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderOffScreen(hidden);

  @override
  void updateRenderObject(BuildContext context, _RenderOffScreen renderObject) => renderObject.hidden = hidden;
}

class _RenderOffScreen extends RenderProxyBox {
  _RenderOffScreen(this.hidden);

  bool hidden;

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (hidden) {
      transform.setZero();
    } else {
      super.applyPaintTransform(child, transform);
    }
  }
}
