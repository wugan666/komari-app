import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/komari_client.dart';
import '../../app/navigation.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/metrics.dart';
import '../../models/node.dart';
import '../../state/instances.dart';
import '../../util/format.dart';
import '../../util/json.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/status.dart';
import '../manage/manage_widgets.dart';
import 'traffic_chart.dart';
import 'traffic_forms.dart';
import 'traffic_models.dart';
import '../../widgets/value_text.dart';

/// 单个节点的流量管理（对应网页 servers/TrafficButton.tsx）：
/// admin:getClientTraffic 当期用量与周期、admin:updateClientTrafficConfig 周期与限额、
/// admin:calibrateClientTraffic 校准、admin:resetClientTrafficCycle 重置；
/// 另用 public:queryMetrics（traffic.up / traffic.down，sum）汇总近 30 天每日流量。
class TrafficPage extends ConsumerStatefulWidget {
  const TrafficPage({super.key, required this.node});

  final Node node;

  @override
  ConsumerState<TrafficPage> createState() => _TrafficPageState();
}

class _TrafficPageState extends ConsumerState<TrafficPage> {
  TrafficLedger? _ledger;
  Object? _loadError;
  bool _busy = false;
  bool _refreshing = false;
  bool _agentMonthRotate = false;
  int? _agentMonthRotateDay;
  List<TrafficDay> _days = const [];
  bool _dailyLoading = false;
  String? _dailyError;
  Timer? _clock;

  KomariClient? get _client => ref.read(clientProvider);
  String get _uuid => widget.node.uuid;

  @override
  void initState() {
    super.initState();
    // 周期剩余时间每分钟刷新一次
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    // 首次加载放到第一帧之后（_reload 会同步 setState）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_reload());
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _reload() async {
    if (_client?.isAdmin != true) return;
    setState(() => _refreshing = true);
    await Future.wait([_load(), _checkAgentConfig(), _loadDaily()]);
    if (mounted) setState(() => _refreshing = false);
  }

  /// admin:getClientTraffic { uuid }
  Future<void> _load() async {
    final client = _client;
    if (client == null) return;
    try {
      final result = asMap(await client.call('admin:getClientTraffic', {'uuid': _uuid}));
      if (!mounted) return;
      setState(() {
        _ledger = TrafficLedger(result);
        _loadError = null;
      });
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  /// admin:getClientTraffic { uuid, check_agent_config: true }：探测被控端的 --month-rotate（不阻塞页面）
  Future<void> _checkAgentConfig() async {
    final client = _client;
    if (client == null) return;
    try {
      final result = TrafficLedger(asMap(await client.call(
        'admin:getClientTraffic',
        {'uuid': _uuid, 'check_agent_config': true},
        const Duration(seconds: 15),
      )));
      if (!mounted) return;
      final day = result.agentMonthRotateDay;
      setState(() {
        _agentMonthRotate = result.agentMonthRotate;
        _agentMonthRotateDay = day >= 1 && day <= 31 ? day : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _agentMonthRotate = false;
        _agentMonthRotateDay = null;
      });
    }
  }

  /// public:queryMetrics：traffic.up / traffic.down 是每次上报的增量，按小时 sum 后再按本地日期汇总
  Future<void> _loadDaily() async {
    final client = _client;
    if (client == null) return;
    setState(() => _dailyLoading = true);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(today.year, today.month, today.day - 29);
    final hours = (now.difference(start).inSeconds / 3600).ceil().clamp(1, 100000);
    try {
      final response = asMap(await client.call(
        'public:queryMetrics',
        {
          'metric_keys': ['traffic.up', 'traffic.down'],
          'entity_id': _uuid,
          'start': start.toUtc().toIso8601String(),
          'end': now.toUtc().toIso8601String(),
          'max_points': hours,
          'aggregation': 'sum',
          'fill_empty': true,
        },
        const Duration(seconds: 30),
      ));
      final upByDay = <DateTime, double>{};
      final downByDay = <DateTime, double>{};
      for (final raw in asList(response['series'])) {
        final series = MetricSeries.fromJson(asMap(raw));
        final isUp = series.key == 'traffic.up';
        if (!isUp && series.key != 'traffic.down') continue;
        for (final point in series.points) {
          final value = point.value;
          if (value == null || !value.isFinite || value <= 0) continue;
          final t = point.time.toLocal();
          final day = DateTime(t.year, t.month, t.day);
          final target = isUp ? upByDay : downByDay;
          target[day] = (target[day] ?? 0) + value;
        }
      }
      final result = [
        for (var offset = 0; offset < 30; offset++)
          () {
            final day = DateTime(start.year, start.month, start.day + offset);
            return TrafficDay(day, upByDay[day] ?? 0, downByDay[day] ?? 0);
          }(),
      ];
      if (!mounted) return;
      setState(() {
        _days = result.any((d) => d.up > 0 || d.down > 0) ? result : const [];
        _dailyError = null;
      });
    } catch (e) {
      if (mounted) setState(() => _dailyError = e.toString());
    } finally {
      if (mounted) setState(() => _dailyLoading = false);
    }
  }

  Future<void> _openConfig() async {
    final ledger = _ledger;
    if (ledger == null) return;
    final saved = await pushPage<bool>(
      context,
      TrafficConfigPage(ledger: ledger, node: widget.node, agentMonthRotateDay: _agentMonthRotateDay),
    );
    if (saved != true || !mounted) return;
    final l10n = context.l10n;
    await _load();
    Dialogs.success(l10n.trafficConfigSaved);
  }

  Future<void> _openCalibration() async {
    final ledger = _ledger;
    if (ledger == null) return;
    final saved = await pushPage<bool>(context, TrafficCalibrationPage(ledger: ledger));
    if (saved != true || !mounted) return;
    final l10n = context.l10n;
    await _load();
    Dialogs.success(l10n.trafficCalibrated);
  }

  /// 清除校准：把目标值设为累计值（与网页 handleClearOffsets 相同）
  Future<void> _clearOffsets() async {
    final l10n = context.l10n;
    final ledger = _ledger;
    final client = _client;
    if (ledger == null || client == null || !ledger.isServerManaged) return;
    final ok = await Dialogs.confirm(
      title: l10n.trafficClearCalibration,
      message: l10n.trafficClearCalibrationMessage,
      confirmText: l10n.trafficClearCalibration,
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await client.call('admin:calibrateClientTraffic', {
        'uuid': _uuid,
        'target_up': ledger.accumulatedUp,
        'target_down': ledger.accumulatedDown,
        'suppress_alert': true,
        'note': l10n.trafficClearCalibration,
      });
      await _load();
      Dialogs.success(l10n.trafficCalibrationCleared);
    } catch (e) {
      Dialogs.banner(l10n.trafficCalibrateFailed(e.toString()), level: BannerLevel.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// admin:resetClientTrafficCycle { uuid }
  Future<void> _reset() async {
    final l10n = context.l10n;
    final client = _client;
    if (client == null) return;
    final ok = await Dialogs.confirm(
      title: l10n.trafficResetCycle,
      message: l10n.trafficResetCycleMessage,
      confirmText: l10n.trafficConfirmReset,
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await client.call('admin:resetClientTrafficCycle', {'uuid': _uuid});
      await _load();
      Dialogs.success(l10n.trafficCycleReset);
    } catch (e) {
      Dialogs.banner(l10n.trafficResetFailed(e.toString()), level: BannerLevel.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // MARK: 当期用量

  String _cycleText(TrafficLedger ledger) {
    final l10n = context.l10n;
    if (!ledger.isServerManaged) return l10n.trafficFollowAgent;
    final start = Format.dateTime(ledger.cycleStartAt);
    final end = ledger.cycleEndAt;
    if (end != null) {
      return '$start – ${Format.dateTime(end)} · ${TrafficText.remaining(l10n, end, DateTime.now())}';
    }
    return '$start · ${l10n.trafficNoAutoReset}';
  }

  Color _usageColor(double fraction) {
    final scheme = context.colorScheme;
    if (fraction >= 0.9) return scheme.error;
    if (fraction >= 0.7) return scheme.warning;
    return scheme.success;
  }

  Widget _usageColumn(String title, double value, double offset) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final caption = AppTextStyle.caption1.of(context).copyWith(color: scheme.onSurfaceVariant);
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 3, children: [
        Text(title, style: caption),
        Text(
          TrafficText.formatBytes(value),
          style: AppTextStyle.subheadline.of(context, emphasized: true).copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
        ),
        if (offset != 0)
          Text(l10n.trafficIncludesOffset(TrafficText.signedBytes(offset)), style: caption.copyWith(fontSize: 11)),
      ]),
    );
  }

  Widget _overview(TrafficLedger ledger) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final up = ledger.effectiveUp.toDouble();
    final down = ledger.effectiveDown.toDouble();
    final serverManaged = ledger.isServerManaged;
    final offsetUp = ledger.offsetUp.toDouble();
    final offsetDown = ledger.offsetDown.toDouble();
    final quotaType = ledger.quotaType;
    final used = TrafficText.quotaUsed(quotaType, up, down);
    final limit = ledger.trafficLimit.toDouble();
    final caption = AppTextStyle.caption1.of(context).copyWith(color: scheme.onSurfaceVariant);
    final fraction = limit > 0 ? (used / limit).clamp(0.0, 1.0) : 0.0;
    final percent = limit > 0 ? (used / limit * 100).round().clamp(0, 100) : 0;
    return detailSection(
      title: l10n.trafficCurrentUsage,
      caption: widget.node.displayName,
      items: [
        if (serverManaged && _agentMonthRotate)
          DecorationListItem(
            leading: GlyphIcon(AppGlyphs.warning, color: scheme.warning),
            title: Text(l10n.trafficAgentMonthRotateWarning, style: AppTextStyle.footnote.of(context)),
          ),
        CaptionRow(_cycleText(ledger)),
        if (limit > 0)
          DecorationListItem(
            title: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 6, children: [
              Row(spacing: 4, children: [
                Text(l10n.trafficQuotaProgress, style: AppTextStyle.subheadline.of(context)),
                Text(TrafficText.limitTypeTitle(l10n, quotaType), style: caption),
                const Spacer(),
                Text(
                  '${TrafficText.formatBytes(used)} / ${TrafficText.formatBytes(limit)} ($percent%)',
                  style: AppTextStyle.footnote.of(context).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ]),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  height: 6,
                  child: Stack(children: [
                    Positioned.fill(child: ColoredBox(color: scheme.surfaceContainerHighest)),
                    FractionallySizedBox(
                      widthFactor: fraction,
                      child: ColoredBox(color: _usageColor(fraction)),
                    ),
                  ]),
                ),
              ),
            ]),
          ),
        DecorationListItem(
          title: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 3, children: [
                Row(spacing: 4, children: [
                  Flexible(child: Text(l10n.trafficCycleTotal, style: caption)),
                  if (serverManaged && (offsetUp != 0 || offsetDown != 0)) ManageBadge(l10n.trafficCalibratedBadge),
                ]),
                Text(
                  TrafficText.formatBytes(up + down),
                  style: AppTextStyle.headline.of(context).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ]),
            ),
            _usageColumn(l10n.upload, up, serverManaged ? offsetUp : 0),
            _usageColumn(l10n.download, down, serverManaged ? offsetDown : 0),
          ]),
        ),
        if (serverManaged && !ledger.hasBaseline) CaptionRow(l10n.trafficWaitingBaseline),
      ],
    );
  }

  // MARK: 每日流量

  Widget _daily() {
    final l10n = context.l10n;
    final List<Widget> items;
    if (_days.isEmpty) {
      items = [
        if (_dailyLoading)
          const DecorationListItem(title: Center(child: ActivityIndicator()))
        else
          CaptionRow(_dailyError ?? l10n.noData),
      ];
    } else {
      final totalUp = _days.fold<double>(0, (s, d) => s + d.up);
      final totalDown = _days.fold<double>(0, (s, d) => s + d.down);
      items = [
        DecorationListItem(
          title: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: TrafficDailyChart(days: _days),
          ),
        ),
        ListItem(
          title: Text(l10n.trafficLast30Days),
          trailing: ValueText(
            '↑ ${TrafficText.formatBytes(totalUp)}  ↓ ${TrafficText.formatBytes(totalDown)}',
            style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
          ),
        ),
      ];
    }
    return generateSection(title: l10n.trafficDailyTitle, footer: l10n.trafficDailyFooter, items: items);
  }

  // MARK: 周期与限额

  Widget _config(TrafficLedger ledger) {
    final l10n = context.l10n;
    final mode = ledger.mode;
    Widget row(String title, String value) => ListItem(title: Text(title), trailing: ValueText(value));
    return generateSection(title: l10n.trafficCycleAndLimit, items: [
      row(l10n.trafficMode, TrafficText.modeTitle(l10n, mode)),
      if (mode == 'monthly') row(l10n.trafficResetDay, l10n.trafficDayOfMonth(ledger.resetDay)),
      if (mode == 'fixed_days') row(l10n.trafficIntervalDays, l10n.trafficDaysCount(ledger.intervalDays)),
      if (mode == 'fixed_days' && ledger.anchorDateText != null) row(l10n.trafficAnchorDate, ledger.anchorDateText!),
      if (ledger.isServerManaged) row(l10n.trafficTimezone, ledger.configuredTimezone ?? l10n.trafficFollowGlobal),
      row(
        l10n.trafficLimit,
        ledger.trafficLimit > 0 ? TrafficText.formatBytes(ledger.trafficLimit) : l10n.trafficUnlimited,
      ),
      row(l10n.trafficLimitType, TrafficText.limitTypeTitle(l10n, ledger.quotaType)),
      if (ledger.calibratedAt != null) row(l10n.trafficLastCalibrated, Format.dateTime(ledger.calibratedAt)),
      ActionRow(
        label: l10n.trafficEditConfig,
        glyph: AppGlyphs.sliders,
        onPressed: _busy ? null : _openConfig,
      ),
    ]);
  }

  // MARK: 校准与重置

  Widget _calibration(TrafficLedger ledger) {
    final l10n = context.l10n;
    final hasOffsets = ledger.offsetUp != 0 || ledger.offsetDown != 0;
    return generateSection(title: l10n.trafficCalibrationAndReset, items: [
      if (!ledger.isServerManaged)
        CaptionRow(l10n.trafficAgentModeHint)
      else ...[
        ActionRow(label: l10n.trafficCalibrate, glyph: AppGlyphs.speed, onPressed: _busy ? null : _openCalibration),
        ActionRow(
          label: l10n.trafficClearCalibration,
          glyph: AppGlyphs.undo,
          onPressed: _busy || !hasOffsets ? null : _clearOffsets,
        ),
        ActionRow(
          label: l10n.trafficResetCycle,
          glyph: AppGlyphs.reset,
          destructive: true,
          onPressed: _busy ? null : _reset,
        ),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isAdmin = ref.watch(clientProvider)?.isAdmin ?? false;
    final ledger = _ledger;
    Widget body;
    if (!isAdmin) {
      body = EmptyView(label: l10n.permissionDenied, description: l10n.trafficAdminOnly);
    } else if (ledger == null && _loadError != null) {
      body = ErrorView(error: l10n.trafficLoadFailed(_loadError.toString()), onRetry: _reload);
    } else if (ledger == null) {
      body = const LoadingView();
    } else {
      body = SectionsView(children: [
        _overview(ledger),
        _daily(),
        _config(ledger),
        _calibration(ledger),
      ]);
    }
    return Scaffold(
      title: l10n.trafficTitle,
      isLoading: (_refreshing && ledger != null) || _busy,
      iconActions: [
        if (isAdmin)
          IconButtonData(glyph: AppGlyphs.refresh, tooltip: l10n.refresh, onPressed: _refreshing ? null : _reload),
      ],
      body: body,
    );
  }
}
