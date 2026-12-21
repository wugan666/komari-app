import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/navigation.dart';
import '../features/instances/instance_form_page.dart';
import '../flclash/ui/ui.dart';
import '../l10n/l10n.dart';
import '../state/instances.dart';
import '../state/nodes.dart';

/// Over a page of live data while refreshing fails: says how old what shows
/// is, or that the panel signed this login out, with the way back.
class StaleBanner extends ConsumerStatefulWidget {
  const StaleBanner({super.key, this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 4)});

  final EdgeInsetsGeometry padding;

  @override
  ConsumerState<StaleBanner> createState() => _StaleBannerState();
}

class _StaleBannerState extends ConsumerState<StaleBanner> {
  Timer? _tick;

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  /// The age ticks while there is an error; nothing runs while all is well.
  void _sync(bool failing) {
    if (failing && _tick == null) {
      _tick = Timer.periodic(const Duration(seconds: 5), (_) {
        if (mounted) setState(() {});
      });
    } else if (!failing) {
      _tick?.cancel();
      _tick = null;
    }
  }

  static String _age(BuildContext context, Duration age) {
    final l10n = context.l10n;
    if (age.inHours > 0) return l10n.agoHours(age.inHours);
    if (age.inMinutes > 0) return l10n.agoMinutes(age.inMinutes);
    return l10n.agoSeconds(age.inSeconds);
  }

  @override
  Widget build(BuildContext context) {
    final (:failing, :stale, :authLost, :updatedAt) = ref.watch(
      nodesProvider.select(
        (s) => (
          failing: s.error != null && s.nodes.isNotEmpty,
          stale: s.isStale,
          authLost: s.authLost,
          updatedAt: s.updatedAt,
        ),
      ),
    );
    _sync(failing);
    // isStale reads the clock: the tick rebuilds, the select may not.
    final show = stale || (failing && ref.read(nodesProvider).isStale);
    if (!show) return const SizedBox.shrink();
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final at = updatedAt;
    final text = authLost
        ? l10n.staleSessionLost
        : l10n.staleOffline(at == null ? '-' : _age(context, DateTime.now().difference(at)));
    return Padding(
      padding: widget.padding,
      child: DecoratedBox(
        decoration: BoxDecoration(color: scheme.errorContainer, borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
          child: Row(
            spacing: 10,
            children: [
              GlyphIcon(authLost ? AppGlyphs.lock : AppGlyphs.wifiOff, size: 18, color: scheme.onErrorContainer),
              Expanded(
                child: Text(text, style: AppTextStyle.footnote.of(context).copyWith(color: scheme.onErrorContainer)),
              ),
              TextButton(
                onPressed: () {
                  final instance = ref.read(instancesProvider).selected;
                  if (authLost && instance != null) {
                    pushPage(context, InstanceFormPage(instance: instance, relogin: true));
                  } else {
                    ref.read(nodesProvider.notifier).refresh(forceNodes: true);
                  }
                },
                child: Text(authLost ? l10n.staleRelogin : l10n.retry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
