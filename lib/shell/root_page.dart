import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/navigation.dart';
import '../features/instances/instance_form_page.dart';
import '../state/instances.dart';
import 'home_shell.dart';

/// 没有面板时显示添加面板；否则进入主界面。会话失效且无法自动登录时弹出重新登录。
class AppRoot extends ConsumerWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(instancesProvider.select((s) => s.relogin), (previous, next) {
      if (next != null && previous == null) {
        final context = rootNavigatorKey.currentContext;
        if (context != null) pushPage(context, InstanceFormPage(instance: next, relogin: true));
      }
    });
    final state = ref.watch(instancesProvider);
    if (state.selected == null) return const InstanceFormPage(onboarding: true);
    return HomeShell(key: ValueKey('${state.selectedId}-${state.revision}'));
  }
}
