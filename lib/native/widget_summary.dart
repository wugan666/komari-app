import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/instances.dart';
import '../state/nodes.dart';
import 'native_bridge.dart';

/// Feeds the Android home screen widget from the live data. Called from the
/// pages that show it, not the shell: a listener there would keep the
/// two-second refresh running behind the settings and manage tabs.
void listenWidgetSummary(WidgetRef ref) {
  ref.listen(nodesProvider, (_, next) {
    final instance = ref.read(instancesProvider).selected;
    if (instance != null && !next.loading && next.error == null) {
      NativeBridge.updateSummary(instance, next.nodes, next.status, throttle: true);
    }
  });
}
