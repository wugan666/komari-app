import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../state/app_lock.dart';

/// Covers the whole app while it is locked, and while it is in the app
/// switcher when the lock is on, so its pages show neither there nor to
/// whoever picks up the unlocked phone. What runs underneath (a terminal, the
/// refreshes) keeps running; only input and sight are cut.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate> with WidgetsBindingObserver {
  bool _locked = false;
  bool _covered = false;
  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _locked = ref.read(appLockProvider).enabled;
    if (_locked) WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lock = ref.read(appLockProvider);
    if (!lock.enabled || AppLockNotifier.authenticating) return;
    switch (state) {
      case AppLifecycleState.inactive:
        setState(() => _covered = true);
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        _leftAt ??= DateTime.now();
        setState(() => _covered = true);
      case AppLifecycleState.resumed:
        final leftAt = _leftAt;
        _leftAt = null;
        final expired = leftAt != null && DateTime.now().difference(leftAt) >= lock.after;
        setState(() {
          _covered = false;
          if (expired) _locked = true;
        });
        if (_locked) unawaited(_unlock());
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _unlock() async {
    if (!mounted || !_locked) return;
    final outcome = await AppLockNotifier.unlock(context.l10n.securityUnlockReason);
    if (!mounted || outcome == UnlockOutcome.failed) return;
    if (outcome == UnlockOutcome.unavailable) await ref.read(appLockProvider.notifier).disableUnavailable();
    if (mounted) setState(() => _locked = false);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appLockProvider, (previous, next) {
      if (!next.enabled && (_locked || _covered)) {
        setState(() {
          _locked = false;
          _covered = false;
        });
      }
    });
    final shut = _locked || _covered;
    return Stack(
      fit: StackFit.expand,
      children: [
        // No taps, keys or screen reader reach the pages behind the cover.
        IgnorePointer(
          ignoring: shut,
          child: ExcludeFocus(
            excluding: shut,
            child: ExcludeSemantics(excluding: shut, child: widget.child),
          ),
        ),
        if (shut) _LockScreen(locked: _locked, onUnlock: _unlock),
      ],
    );
  }
}

class _LockScreen extends StatelessWidget {
  const _LockScreen({required this.locked, required this.onUnlock});

  /// Locked shows the unlock button; otherwise a plain cover for the app
  /// switcher.
  final bool locked;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    return ColoredBox(
      color: scheme.surface,
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              GlyphIcon(AppGlyphs.lock, size: 48, color: scheme.primary),
              Text('Komari', style: AppTextStyle.title1.of(context, emphasized: true)),
              if (locked) ...[
                Text(
                  l10n.securityLocked,
                  style: AppTextStyle.body.of(context).copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                FilledButton(onPressed: onUnlock, child: Text(l10n.securityUnlock)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
