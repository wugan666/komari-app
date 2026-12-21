import 'package:flutter/widgets.dart';

import '../../api/komari_exception.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../util/format.dart';
import '../../widgets/status.dart';

/// Shared bits of the panel admin pages.

/// Sections as SectionsView lays them out, under prism_ui's pull-to-refresh.
class PanelRefreshView extends StatefulWidget {
  const PanelRefreshView({super.key, required this.onRefresh, required this.slivers, this.controller});

  final Future<void> Function() onRefresh;

  /// Sliver sections: generateSliverSection, or SliverToBoxAdapter around generateSection.
  final List<Widget> slivers;
  final ScrollController? controller;

  @override
  State<PanelRefreshView> createState() => _PanelRefreshViewState();
}

class _PanelRefreshViewState extends State<PanelRefreshView> {
  ScrollController? _own;

  ScrollController get _controller => widget.controller ?? (_own ??= ScrollController());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshScrollView(
      controller: _controller,
      // The refresh row sits under the bar's inset; the sections then start right after it.
      padding: EdgeInsets.only(top: context.contentTopPadding),
      semanticChildCount: widget.slivers.length,
      onRefresh: widget.onRefresh,
      label: context.l10n.refresh,
      sliver: TopInsetScope(inset: 0, child: SliverSections(bottom: 16, slivers: widget.slivers)),
    );
  }
}

/// Full-page state for a failed first load: an older panel, a key without the scope, or the error.
Widget panelErrorView(BuildContext context, Object error, {required String scope, VoidCallback? onRetry}) {
  final l10n = context.l10n;
  if (error is KomariException && error.isUnsupported) {
    return EmptyView(label: l10n.serverUnsupported, description: l10n.panelUnsupportedHint);
  }
  if (error is KomariException && error.isPermissionDenied) {
    return EmptyView(
      label: l10n.permissionDenied,
      description: l10n.panelScopeHint(scope),
      illustration: NullStatusIllustration.permission,
    );
  }
  return ErrorView(error: error, onRetry: onRetry);
}

/// The text for an error shown inline (banner, notice).
String panelErrorText(AppLocalizations l10n, Object error, {String? scope}) {
  if (error is KomariException && error.isPermissionDenied) {
    return scope == null ? l10n.permissionDenied : '${l10n.permissionDenied} · ${l10n.panelScopeHint(scope)}';
  }
  return error.toString();
}

/// "3 min ago" for recent times, the date and time past a week.
String panelRelativeTime(AppLocalizations l10n, DateTime? time, {DateTime? now}) {
  if (time == null) return '–';
  final diff = (now ?? DateTime.now()).difference(time);
  if (diff.isNegative || diff.inMinutes < 1) return l10n.panelJustNow;
  if (diff.inHours < 1) return l10n.panelMinutesAgo(diff.inMinutes);
  if (diff.inDays < 1) return l10n.panelHoursAgo(diff.inHours);
  if (diff.inDays < 7) return l10n.panelDaysAgo(diff.inDays);
  return Format.dateTime(time);
}

/// Seconds in the largest unit that divides them: "30 s", "3 min", "1 h", "1 min 30 s".
String panelDuration(AppLocalizations l10n, int seconds) {
  if (seconds > 0 && seconds % 3600 == 0) return l10n.panelHours(seconds ~/ 3600);
  if (seconds >= 60 && seconds % 60 == 0) return l10n.panelMinutes(seconds ~/ 60);
  if (seconds > 60) return l10n.panelMinutesSeconds(seconds ~/ 60, seconds % 60);
  return l10n.panelSeconds(seconds);
}

/// Caption-sized secondary text for a row's subtitle.
class PanelCaption extends StatelessWidget {
  const PanelCaption(this.text, {super.key, this.maxLines = 1, this.color});

  final String text;
  final int maxLines;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: maxLines,
    overflow: TextOverflow.ellipsis,
    style: AppTextStyle.caption1
        .of(context)
        .copyWith(
          color: color ?? context.colorScheme.onSurfaceVariant,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
  );
}

/// One labelled value in a details dialog; long values wrap and can be selected.
class PanelDetailField extends StatelessWidget {
  const PanelDetailField(this.label, this.value, {super.key, this.monospace = false});

  final String label;
  final String value;
  final bool monospace;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final body = AppTextStyle.subheadline.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(label, style: AppTextStyle.caption1.of(context).copyWith(color: scheme.onSurfaceVariant)),
        SelectableText(value.isEmpty ? '–' : value, style: monospace ? body.copyWith(fontFamily: 'monospace') : body),
      ],
    );
  }
}
