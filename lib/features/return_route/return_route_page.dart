import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/komari_client.dart';
import '../../api/komari_exception.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/node.dart';
import '../../state/instances.dart';
import '../../util/dates.dart';
import '../../util/format.dart';
import '../../util/json.dart';
import '../manage/manage_widgets.dart';

/// 三网回程（与 AzureWare 主题 ReturnRoutePanel 相同的流程）：
/// admin:probeReturnRoute 发起采集，public:getReturnRouteHistory 读取结果，
/// 最近一次采集为 pending 时每 3 秒轮询一次。游客只能查看已有结果。
class ReturnRoutePage extends ConsumerStatefulWidget {
  const ReturnRoutePage({super.key, required this.node});

  final Node node;

  @override
  ConsumerState<ReturnRoutePage> createState() => _ReturnRoutePageState();
}

// MARK: 数据（internal/returnroute/types.go、service.go）

class _Hop {
  _Hop(this.json);
  final Map<String, dynamic> json;
  int get ttl => asInt(json['ttl']) ?? 0;
  String get ip => asString(json['ip']) ?? '';
  double? get rttMs => asDouble(json['rtt_ms']);
  String get asn => asString(json['asn']) ?? '';
  bool get masked => asBool(json['masked']) ?? false;
}

class _Classification {
  _Classification(this.json);
  final Map<String, dynamic> json;
  String get label => asString(json['label']) ?? '';
  String get grade => asString(json['grade']) ?? '';
  String get confidence => asString(json['confidence']) ?? '';
  String get evidence => asString(json['evidence']) ?? '';
}

class _Route {
  _Route(this.json);
  final Map<String, dynamic> json;
  String get carrier => asString(json['carrier']) ?? '';
  String get target => asString(json['target']) ?? '';
  bool get reached => asBool(json['reached']) ?? false;
  List<_Hop> get hops => asList(json['hops']).map((h) => _Hop(asMap(h))).toList();
  String get error => asString(json['error']) ?? '';
  _Classification? get classification =>
      json['classification'] == null ? null : _Classification(asMap(json['classification']));
  String get changedFrom => asString(json['changed_from']) ?? '';
  int get responseCount => hops.where((h) => h.ip.isNotEmpty || h.masked).length;
}

class _Attempt {
  _Attempt(this.json);
  final Map<String, dynamic> json;
  String get id => asString(json['id']) ?? '';
  String get state => asString(json['state']) ?? '';
  DateTime? get startedAt => parseKomariDate(json['started_at']);
  DateTime? get finishedAt => parseKomariDate(json['finished_at']);
  String get error => asString(json['error']) ?? '';
}

class _Snapshot {
  _Snapshot(this.json);
  final Map<String, dynamic> json;
  String get city => asString(json['city']) ?? '';
  DateTime? get measuredAt => parseKomariDate(json['measured_at']);
  List<_Route> get routes => asList(json['routes']).map((r) => _Route(asMap(r))).toList();
}

class _Detail {
  _Detail(this.json);
  final Map<String, dynamic> json;
  _Attempt? get latestAttempt => json['latest_attempt'] == null ? null : _Attempt(asMap(json['latest_attempt']));
  _Snapshot? get snapshot => json['snapshot'] == null ? null : _Snapshot(asMap(json['snapshot']));
  List<_Attempt> get history => asList(json['history']).map((a) => _Attempt(asMap(a))).toList();
  int get historyLimit => asInt(json['history_limit']) ?? 20;
  int get cooldownSeconds => asInt(json['cooldown_seconds']) ?? 120;
}

const _cities = ['beijing', 'shanghai', 'guangzhou'];

class _ReturnRoutePageState extends ConsumerState<ReturnRoutePage> {
  String _city = 'beijing';
  String _selected = '';
  _Detail? _detail;
  bool _loading = false;
  bool _starting = false;
  String? _error;
  int _generation = 0;
  Timer? _poll;

  /// 连续轮询失败次数，用于退避
  int _pollFailures = 0;
  Timer? _tick;
  final Set<String> _expanded = {};

  KomariClient? get _client => ref.read(clientProvider);
  bool get _pending => _detail?.latestAttempt?.state == 'pending';

  @override
  void initState() {
    super.initState();
    // 首次加载放到第一帧之后（_load 会同步 setState）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load(reset: true));
    });
  }

  @override
  void dispose() {
    _generation++;
    _poll?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  /// 同一城市的冷却剩余秒数：最近一次采集的 started_at + cooldown_seconds - 现在
  int get _remaining {
    final detail = _detail;
    final started = detail?.latestAttempt?.startedAt;
    if (detail == null || started == null) return 0;
    final left = started.add(Duration(seconds: detail.cooldownSeconds)).difference(DateTime.now());
    return left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
  }

  void _syncTick() {
    if (_remaining > 0) {
      _tick ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {});
        if (_remaining <= 0) {
          _tick?.cancel();
          _tick = null;
        }
      });
    } else {
      _tick?.cancel();
      _tick = null;
    }
  }

  /// public:getReturnRouteHistory { uuid, city, id }，id 为空时取最近一次有效采集
  Future<void> _load({bool reset = false}) async {
    final client = _client;
    if (client == null) return;
    _poll?.cancel();
    _poll = null;
    final version = ++_generation;
    setState(() {
      if (reset) _detail = null;
      _loading = true;
      _error = null;
    });
    try {
      final result = _Detail(
        asMap(
          await client.call('public:getReturnRouteHistory', {'uuid': widget.node.uuid, 'city': _city, 'id': _selected}),
        ),
      );
      if (version != _generation || !mounted) return;
      setState(() => _detail = result);
      _syncTick();
      _pollFailures = 0;
      if (result.latestAttempt?.state == 'pending') _schedulePoll(const Duration(seconds: 3));
    } catch (e) {
      if (version == _generation && mounted) {
        setState(() => _error = _requestError(e));
        // 采集仍在进行时不能停止轮询，否则页面一直停在采集中：按 3、6、12、24、30 秒退避重试
        if (_pending) {
          _schedulePoll(Duration(seconds: math.min(30, 3 << math.min(_pollFailures, 4))));
          _pollFailures++;
        }
      }
    } finally {
      if (version == _generation && mounted) setState(() => _loading = false);
    }
  }

  /// 页面销毁后 _poll 已取消；回调里再检查一次 mounted
  void _schedulePoll(Duration delay) {
    _poll?.cancel();
    _poll = Timer(delay, () {
      _poll = null;
      if (mounted) unawaited(_load());
    });
  }

  /// admin:probeReturnRoute { uuid, city } → 采集任务，随后读取并轮询结果
  Future<void> _probe() async {
    final client = _client;
    if (client == null || _starting || _pending) return;
    _poll?.cancel();
    _poll = null;
    final version = ++_generation;
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      await client.call('admin:probeReturnRoute', {'uuid': widget.node.uuid, 'city': _city});
      if (version != _generation || !mounted) return;
      _selected = '';
      await _load();
    } catch (e) {
      if (version == _generation && mounted) setState(() => _error = _requestError(e));
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  void _setCity(String city) {
    if (city == _city) return;
    setState(() {
      _city = city;
      _selected = '';
      _expanded.clear();
    });
    unawaited(_load(reset: true));
  }

  void _setSelected(String id) {
    if (id == _selected) return;
    setState(() => _selected = id);
    unawaited(_load());
  }

  // MARK: 文案（与主题 utils/returnRoute.ts 一致）

  String _cityName(String id) {
    final l10n = context.l10n;
    return switch (id) {
      'beijing' => l10n.routeCityBeijing,
      'shanghai' => l10n.routeCityShanghai,
      'guangzhou' => l10n.routeCityGuangzhou,
      _ => id,
    };
  }

  String _carrierName(String carrier) {
    final l10n = context.l10n;
    return switch (carrier) {
      'CT' => l10n.routeCarrierCT,
      'CU' => l10n.routeCarrierCU,
      'CM' => l10n.routeCarrierCM,
      _ => carrier,
    };
  }

  /// internal/returnroute/classify.go 中识别的骨干 ASN
  String _asnLabel(String asn) {
    final name = switch (asn) {
      'AS4809' => '${_carrierName('CT')} CN2',
      'AS4134' => '${_carrierName('CT')} 163',
      'AS23764' => '${_carrierName('CT')} CTGNet',
      'AS9929' => '${_carrierName('CU')} 9929',
      'AS10099' => '${_carrierName('CU')} CUG',
      'AS4837' => '${_carrierName('CU')} 4837',
      'AS58807' => '${_carrierName('CM')} CMIN2',
      'AS58453' => '${_carrierName('CM')} CMI',
      'AS9808' => '${_carrierName('CM')} CMNET',
      _ => null,
    };
    return name == null ? asn : '$asn · $name';
  }

  Color _tone(_Classification? classification) {
    final scheme = context.colorScheme;
    return switch (classification?.confidence) {
      'inconclusive' => scheme.onSurfaceVariant,
      'mixed' => scheme.warning,
      _ => classification?.grade == '精品' ? scheme.success : scheme.primary,
    };
  }

  String _failure(String code) {
    final l10n = context.l10n;
    return switch (code) {
      'remote_control_disabled' => l10n.routeFailRemoteDisabled,
      'python_missing' => l10n.routeFailPythonMissing,
      'permission_denied' => l10n.routeFailPermission,
      'network_unavailable' => l10n.routeFailNetwork,
      'destination_unreachable' => l10n.routeFailUnreachable,
      'unsupported_platform' => l10n.routeFailPlatform,
      'no_reply' => l10n.routeFailNoReply,
      'timed_out' => l10n.routeFailTimeout,
      'offline' => l10n.routeFailOffline,
      'collection_failed' => l10n.routeFailCollection,
      'invalid_report' => l10n.routeFailInvalidReport,
      _ => l10n.routeFailUnknown,
    };
  }

  /// 主控错误文本（internal/returnroute/service.go 的 Err*）映射为提示
  String _requestError(Object error) {
    final l10n = context.l10n;
    final text = error.toString();
    if (text.contains('two minutes')) return l10n.routeErrCooldown;
    if (text.contains('already running') || text.contains('limit of four')) return l10n.routeErrBusy;
    if (text.contains('node is offline')) return _failure('offline');
    if (text.contains('Linux')) return _failure('unsupported_platform');
    if (error is KomariException && error.isUnsupported) return l10n.routeErrUnsupported;
    if (error is KomariException && (error.isPermissionDenied || error.isUnauthorized)) return l10n.routeErrPermission;
    final lower = text.toLowerCase();
    if (lower.contains('not found') || lower.contains('not registered') || lower.contains('unknown method')) {
      return l10n.routeErrUnsupported;
    }
    return text.isEmpty ? l10n.routeErrGeneric : text;
  }

  // MARK: 界面

  Widget _probeButton() {
    final l10n = context.l10n;
    final remaining = _remaining;
    final busy = _starting || _pending;
    final label = busy
        ? l10n.routeProbing
        : remaining > 0
        ? l10n.routeRetryAfter(remaining)
        : l10n.routeProbe;
    final enabled = !busy && remaining <= 0 && !(_detail == null && _loading);
    return Padding(
      // Clear of the section footer above it.
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: enabled ? _probe : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              if (busy) const ActivityIndicator(size: 16) else const GlyphIcon(AppGlyphs.nodeGroup, size: 18),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summary(_Route route) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final classification = route.classification;
    final tone = _tone(classification);
    final caption = AppTextStyle.caption1.of(context).copyWith(color: scheme.onSurfaceVariant);
    return DecorationListItem(
      title: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Row(
              spacing: 8,
              children: [
                DecoratedBox(
                  decoration: ShapeDecoration(
                    color: tone.opacity15,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                      side: BorderSide(color: tone.opacity30),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Text(
                      (classification?.label ?? '').isEmpty ? '—' : classification!.label,
                      style: AppTextStyle.subheadline.of(context, emphasized: true).copyWith(color: tone),
                    ),
                  ),
                ),
                if ((classification?.grade ?? '').isNotEmpty) Text(classification!.grade, style: caption),
              ],
            ),
            if ((classification?.evidence ?? '').isNotEmpty) Text(classification!.evidence, style: caption),
            if (route.changedFrom.isNotEmpty)
              Text(l10n.routeChangedFrom(route.changedFrom), style: caption.copyWith(color: scheme.warning)),
          ],
        ),
      ),
    );
  }

  List<Widget> _hops(_Route route) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final caption = AppTextStyle.caption1.of(context).copyWith(color: scheme.onSurfaceVariant);
    final mono = AppTextStyle.footnote.of(context).copyWith(fontFamily: 'monospace');
    return [
      DecorationListItem(title: SelectableText(l10n.routeHopTarget(route.target), style: caption)),
      if (route.error.isNotEmpty) CaptionRow(_failure(route.error)),
      for (final hop in route.hops)
        DecorationListItem(
          leading: SizedBox(
            width: 24,
            child: Text('${hop.ttl}', style: caption.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          ),
          title: hop.ip.isNotEmpty
              ? SelectableText(hop.ip, style: mono)
              : Text(hop.masked ? l10n.routeHopMasked : '*', style: mono.copyWith(color: scheme.onSurfaceVariant)),
          subtitle: hop.asn.isEmpty
              ? null
              : Text(_asnLabel(hop.asn), style: AppTextStyle.caption2.of(context).copyWith(color: scheme.primary)),
          trailing: Text(
            hop.rttMs == null ? '—' : '${hop.rttMs!.toStringAsFixed(1)} ms',
            style: caption.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
    ];
  }

  List<Widget> _snapshotSections(_Snapshot snapshot) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final measured = snapshot.measuredAt;
    final stale = measured != null && DateTime.now().difference(measured).inSeconds > 7 * 86400;
    final history = _detail?.history ?? const <_Attempt>[];
    final caption = AppTextStyle.footnote.of(context).copyWith(color: scheme.onSurfaceVariant);
    final city = snapshot.city.isEmpty ? _city : snapshot.city;
    return [
      generateSection(
        items: [
          DecorationListItem(
            title: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: _selected.isEmpty ? l10n.routeLatestValid : l10n.routeHistoryRecord),
                  TextSpan(text: ' · ${Format.dateTime(measured)}'),
                  if (stale)
                    TextSpan(
                      text: ' · ${l10n.routeStale}',
                      style: TextStyle(color: scheme.warning),
                    ),
                ],
              ),
              style: caption,
            ),
          ),
          if (history.isNotEmpty)
            ListItem<String>.options(
              title: Text(l10n.routeHistory),
              options: ['', for (final entry in history) entry.id],
              value: history.any((e) => e.id == _selected) ? _selected : '',
              textBuilder: (id) {
                if (id.isEmpty) return l10n.routeLatestValidResult;
                final entry = history.firstWhere((e) => e.id == id);
                return Format.dateTime(entry.finishedAt ?? entry.startedAt);
              },
              onChanged: _setSelected,
            ),
        ],
      ),
      for (final route in snapshot.routes)
        detailSection(
          title: '${_carrierName(route.carrier)} · ${_cityName(city)}',
          trailing: Text(
            route.reached ? l10n.routeReached : l10n.routePartial,
            style: AppTextStyle.footnote
                .of(context)
                .copyWith(color: route.reached ? scheme.success : scheme.onSurfaceVariant),
          ),
          items: [
            _summary(route),
            ListItem(
              leading: const GlyphIcon(AppGlyphs.listAdd),
              title: Text(l10n.routeShowHops),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  Text(l10n.routeResponses(route.responseCount)),
                  GlyphIcon(_expanded.contains(route.carrier) ? AppGlyphs.chevronUp : AppGlyphs.chevronDown),
                ],
              ),
              onTap: () => setState(() {
                if (!_expanded.remove(route.carrier)) _expanded.add(route.carrier);
              }),
            ),
            if (_expanded.contains(route.carrier)) ..._hops(route),
          ],
        ),
      ListFooter(text: l10n.routeFooter(_detail?.historyLimit ?? 20), last: true),
    ];
  }

  Widget _emptyState() {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      child: Column(
        spacing: 8,
        children: [
          GlyphIcon(AppGlyphs.nodeGroup, size: 40, color: scheme.onSurfaceVariant.opacity38),
          Text(
            _pending ? l10n.routeCollectingFirst : l10n.routeNoRecords,
            style: AppTextStyle.subheadline.of(context).copyWith(color: scheme.onSurfaceVariant),
          ),
          Text(
            l10n.routeEmptyHint,
            textAlign: TextAlign.center,
            style: AppTextStyle.caption1.of(context).copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final isAdmin = ref.watch(clientProvider)?.isAdmin ?? false;
    final detail = _detail;
    final snapshot = detail?.snapshot;
    final latest = detail?.latestAttempt;
    return Scaffold(
      title: l10n.routeTitle,
      isLoading: _loading && detail != null,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: l10n.routeRefresh,
          onPressed: _loading || _starting ? null : () => _load(),
        ),
      ],
      body: SectionsView(
        children: [
          detailSection(
            title: l10n.routeLinesTitle,
            caption: widget.node.displayName,
            footer: l10n.routeLinesFooter,
            items: [
              DecorationListItem(
                title: IgnorePointer(
                  ignoring: _starting,
                  child: SegmentedControl<String>(
                    segments: [for (final c in _cities) (c, l10n.routeCityCarriers(_cityName(c)))],
                    value: _city,
                    onChanged: _setCity,
                  ),
                ),
              ),
            ],
          ),
          if (isAdmin) _probeButton(),
          if (_error != null) InlineNotice(message: _error!, padding: const EdgeInsets.only(top: 12)),
          if (_pending)
            generateSection(
              items: [
                DecorationListItem(
                  leading: const ActivityIndicator(size: 18),
                  title: Text(
                    l10n.routePendingHint(_cityName(_city)),
                    style: AppTextStyle.footnote.of(context).copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            )
          else if (latest != null && latest.state == 'failed')
            generateSection(
              items: [
                DecorationListItem(
                  leading: GlyphIcon(AppGlyphs.warning, color: scheme.warning),
                  title: Text(
                    _failure(latest.error),
                    style: AppTextStyle.footnote.of(context).copyWith(color: scheme.warning),
                  ),
                ),
              ],
            ),
          if (snapshot != null)
            ..._snapshotSections(snapshot)
          else if (_loading && detail == null)
            generateSection(
              items: [
                DecorationListItem(
                  leading: const ActivityIndicator(size: 18),
                  title: Text(
                    l10n.routeLoadingRecords,
                    style: AppTextStyle.footnote.of(context).copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
              ],
            )
          else if (!_loading && _error == null)
            _emptyState(),
        ],
      ),
    );
  }
}
