import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/node.dart';
import '../../state/instances.dart';
import '../manage/manage_widgets.dart';
import 'traffic_models.dart';
import '../../widgets/value_text.dart';

/// 周期与限额表单（校验与网页 handleConfigSave 一致）：admin:updateClientTrafficConfig。保存成功后 pop(true)。
class TrafficConfigPage extends ConsumerStatefulWidget {
  const TrafficConfigPage({super.key, required this.ledger, required this.node, this.agentMonthRotateDay});

  final TrafficLedger ledger;
  final Node node;
  final int? agentMonthRotateDay;

  @override
  ConsumerState<TrafficConfigPage> createState() => _TrafficConfigPageState();
}

class _TrafficConfigPageState extends ConsumerState<TrafficConfigPage> {
  late String _mode = widget.ledger.mode;
  late final _resetDay = TextEditingController(text: '${widget.ledger.resetDay}');
  late final _intervalDays = TextEditingController(text: '${widget.ledger.intervalDays}');
  late final _timezone = TextEditingController(text: widget.ledger.configuredTimezone ?? '');

  /// 预填的是取整后的显示值：没改动时不发送 traffic_limit，主控保留原来的精确值
  late final _limitPrefill = TrafficText.formatBytes(widget.ledger.trafficLimit);
  late final _limit = TextEditingController(text: _limitPrefill);
  late String _anchorDate = widget.ledger.anchorDateText ?? TrafficText.today(_timezone.text).toString();
  late String _limitType = widget.ledger.quotaType;
  bool _preserveUsage = false;
  bool _touchedResetDay = false;
  bool _touchedAnchor = false;
  bool _touchedPreserve = false;
  bool _saving = false;
  String? _error;

  TrafficLedger get _ledger => widget.ledger;
  bool get _switchingFromAgent => !_ledger.isServerManaged && _mode != 'agent';
  double get _effectiveUp => _ledger.effectiveUp.toDouble();
  double get _effectiveDown => _ledger.effectiveDown.toDouble();

  bool get _showAutofillHint =>
      _switchingFromAgent &&
      widget.agentMonthRotateDay != null &&
      ((_mode == 'monthly' && !_touchedResetDay) || (_mode == 'fixed_days' && !_touchedAnchor));

  @override
  void initState() {
    super.initState();
    _applyAutofill();
  }

  @override
  void dispose() {
    for (final c in [_resetDay, _intervalDays, _timezone, _limit]) {
      c.dispose();
    }
    super.dispose();
  }

  void _setMode(String next) {
    setState(() {
      if (next == 'fixed_days' && _anchorDate.isEmpty) _anchorDate = TrafficText.today(_timezone.text).toString();
      _mode = next;
      _applyAutofill();
    });
  }

  /// 从跟随被控端切到服务端模式时，若检测到被控端配置了 --month-rotate，自动填入日期并默认保留当前用量
  void _applyAutofill() {
    final day = widget.agentMonthRotateDay;
    if (_ledger.isServerManaged || day == null || _mode == 'agent') return;
    if (_mode == 'monthly' && !_touchedResetDay) _resetDay.text = '$day';
    if (_mode == 'fixed_days' && !_touchedAnchor) {
      _anchorDate = TrafficText.lastResetDate(day, _timezone.text).toString();
    }
    if (!_touchedPreserve && (_effectiveUp > 0 || _effectiveDown > 0)) _preserveUsage = true;
  }

  void _fillBilling() {
    final cycle = widget.node.billingCycle ?? 0;
    if (cycle <= 0) {
      setState(() => _error = context.l10n.trafficNoBillingCycle);
      return;
    }
    final expired = widget.node.json['expired_at'];
    final raw = expired is String && expired.length >= 10 ? expired.substring(0, 10) : '';
    setState(() {
      _touchedAnchor = true;
      _anchorDate = raw.isNotEmpty && !raw.startsWith('0001-') ? raw : TrafficText.today(_timezone.text).toString();
      _intervalDays.text = '$cycle';
      _mode = 'fixed_days';
    });
  }

  Future<void> _pickAnchor() async {
    final picked = await pickDate(
      context,
      title: context.l10n.trafficAnchorDate,
      initial: YMD.tryParse(_anchorDate) ?? TrafficText.today(_timezone.text),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _anchorDate = picked.toString();
      _touchedAnchor = true;
    });
  }

  static final _timezonePattern = RegExp(r'^[A-Za-z][A-Za-z0-9_+\-]*(?:/[A-Za-z0-9_+\-]+)*$');

  Future<void> _save() async {
    final l10n = context.l10n;
    final client = ref.read(clientProvider);
    if (client == null) return;
    final limitChanged = _limit.text.trim() != _limitPrefill;
    final limit = limitChanged ? TrafficText.parseBytes(_limit.text) : null;
    if (limitChanged && (limit == null || limit < 0)) {
      setState(() => _error = l10n.trafficInvalidBytes);
      return;
    }
    final resetValue = int.tryParse(_resetDay.text.trim());
    final intervalValue = int.tryParse(_intervalDays.text.trim());
    if (_mode == 'monthly' && (resetValue == null || resetValue < 1 || resetValue > 31)) {
      setState(() => _error = l10n.trafficInvalidResetDay);
      return;
    }
    if (_mode == 'fixed_days' && (intervalValue == null || intervalValue < 1 || intervalValue > 36500)) {
      setState(() => _error = l10n.trafficInvalidIntervalDays);
      return;
    }
    if (_mode == 'fixed_days' && YMD.tryParse(_anchorDate) == null) {
      setState(() => _error = l10n.trafficInvalidAnchor);
      return;
    }
    final zone = _timezone.text.trim();
    if (zone.isNotEmpty && !_timezonePattern.hasMatch(zone)) {
      setState(() => _error = l10n.trafficInvalidTimezone);
      return;
    }
    final payload = <String, dynamic>{
      'uuid': widget.node.uuid,
      'mode': _mode,
      'reset_day': resetValue ?? 1,
      'interval_days': intervalValue ?? 30,
      'timezone': zone,
      'traffic_limit': ?limit,
      'traffic_limit_type': _limitType,
    };
    if (_mode == 'fixed_days') payload['anchor_date'] = _anchorDate;
    if (_switchingFromAgent && _preserveUsage) payload['preserve_current_usage'] = true;
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      await client.call('admin:updateClientTrafficConfig', payload);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = l10n.trafficSaveFailed(e.toString()));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final billingCycle = widget.node.billingCycle ?? 0;
    final hasUsage = _effectiveUp + _effectiveDown > 0;
    return Scaffold(
      title: l10n.trafficCycleAndLimit,
      confirmationAction: IconButtonData(
        glyph: AppGlyphs.check,
        tooltip: l10n.trafficSaveConfig,
        isLoading: _saving,
        onPressed: _saving ? null : _save,
      ),
      body: SectionsView(
        banner: _error == null ? null : InlineNotice(message: _error!),
        children: [
          generateSection(
            title: l10n.trafficCyclePeriod,
            footer: _mode == 'monthly' ? l10n.trafficMonthlyFooter : null,
            items: [
              ListItem<String>.options(
                title: Text(l10n.trafficMode),
                options: TrafficText.modes,
                value: _mode,
                textBuilder: (m) => TrafficText.modeTitle(l10n, m),
                onChanged: _setMode,
              ),
              if (_mode == 'monthly')
                FormRow(
                  title: l10n.trafficResetDay,
                  trailing: FormRowTextField(
                    controller: _resetDay,
                    hintText: '1',
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() => _touchedResetDay = true),
                  ),
                ),
              if (_mode == 'fixed_days')
                FormRow(
                  title: l10n.trafficIntervalDays,
                  trailing: FormRowTextField(
                    controller: _intervalDays,
                    hintText: '30',
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                ),
              if (_mode == 'fixed_days')
                ListItem(title: Text(l10n.trafficAnchorDate), trailing: ValueText(_anchorDate), onTap: _pickAnchor),
              if (_mode != 'agent')
                FormRow(
                  title: l10n.trafficTimezone,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: FormRowTextField(
                          controller: _timezone,
                          hintText: l10n.trafficTimezoneHint,
                          autocorrect: false,
                          enableSuggestions: false,
                        ),
                      ),
                      PopupAnchor(
                        targetBuilder: (open) => MinIconButtonTheme(
                          child: IconButton(
                            tooltip: l10n.trafficTimezone,
                            icon: const GlyphIcon(AppGlyphs.language),
                            onPressed: open,
                          ),
                        ),
                        popupBuilder: (_) => PopupMenu(
                          maxVisibleItems: 8,
                          items: [
                            PopupMenuItem(
                              label: l10n.trafficFollowGlobal,
                              checked: _timezone.text.trim().isEmpty,
                              onPressed: () => setState(() => _timezone.text = ''),
                            ),
                            for (final zone in TrafficText.timezoneSuggestions)
                              PopupMenuItem(
                                label: zone,
                                checked: _timezone.text.trim() == zone,
                                onPressed: () => setState(() => _timezone.text = zone),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          generateSection(
            title: l10n.trafficQuota,
            footer: l10n.trafficLimitFooter,
            items: [
              FormRow(
                title: l10n.trafficLimit,
                trailing: FormRowTextField(
                  controller: _limit,
                  hintText: '0 B',
                  autocorrect: false,
                  enableSuggestions: false,
                ),
              ),
              ListItem<String>.options(
                title: Text(l10n.trafficLimitType),
                options: TrafficText.limitTypes,
                value: _limitType,
                textBuilder: (t) => TrafficText.limitTypeTitle(l10n, t),
                onChanged: (t) => setState(() => _limitType = t),
              ),
            ],
          ),
          if (_switchingFromAgent && (hasUsage || _showAutofillHint))
            generateSection(
              footer: _showAutofillHint ? l10n.trafficAutofillHint(widget.agentMonthRotateDay!) : null,
              items: [
                if (hasUsage)
                  ListItem.toggle(
                    title: Text(
                      l10n.trafficPreserveUsage(
                        TrafficText.formatBytes(_effectiveUp),
                        TrafficText.formatBytes(_effectiveDown),
                      ),
                    ),
                    value: _preserveUsage,
                    onChanged: (v) => setState(() {
                      _preserveUsage = v;
                      _touchedPreserve = true;
                    }),
                  )
                else
                  CaptionRow(l10n.trafficAutofillHint(widget.agentMonthRotateDay!)),
              ],
            ),
          if (billingCycle > 0)
            generateSection(
              footer: l10n.trafficFillBillingFooter(billingCycle),
              items: [ActionRow(label: l10n.trafficFillBilling, onPressed: _fillBilling)],
            ),
        ],
      ),
    );
  }
}

// MARK: - 流量校准

enum _CalibrationMode { targets, total, deltas }

class _Preview {
  const _Preview(this.up, this.down, this.offsetUp, this.offsetDown);
  final double up;
  final double down;
  final double offsetUp;
  final double offsetDown;
}

/// 流量校准：admin:calibrateClientTraffic { uuid, target_up?, target_down?, target_total?, delta_up?, delta_down?, suppress_alert, note? }。
/// 成功后 pop(true)。
class TrafficCalibrationPage extends ConsumerStatefulWidget {
  const TrafficCalibrationPage({super.key, required this.ledger});

  final TrafficLedger ledger;

  @override
  ConsumerState<TrafficCalibrationPage> createState() => _TrafficCalibrationPageState();
}

class _TrafficCalibrationPageState extends ConsumerState<TrafficCalibrationPage> {
  _CalibrationMode _mode = _CalibrationMode.targets;

  // 预填的是取整后的显示值；没改动的字段按「不修改」处理，否则会把该方向挪动取整误差
  late final _upPrefill = TrafficText.formatBytes(widget.ledger.effectiveUp);
  late final _downPrefill = TrafficText.formatBytes(widget.ledger.effectiveDown);
  late final _totalPrefill = TrafficText.formatBytes(widget.ledger.effectiveUp + widget.ledger.effectiveDown);
  late final _targetUp = TextEditingController(text: _upPrefill);
  late final _targetDown = TextEditingController(text: _downPrefill);
  late final _targetTotal = TextEditingController(text: _totalPrefill);
  final _deltaUp = TextEditingController();
  final _deltaDown = TextEditingController();
  final _note = TextEditingController();
  bool _suppressAlert = true;
  bool _saving = false;
  String? _error;

  TrafficLedger get _ledger => widget.ledger;

  List<_CalibrationMode> get _modes => _ledger.quotaType == 'sum'
      ? const [_CalibrationMode.targets, _CalibrationMode.total, _CalibrationMode.deltas]
      : const [_CalibrationMode.targets, _CalibrationMode.deltas];

  @override
  void initState() {
    super.initState();
    for (final c in [_targetUp, _targetDown, _targetTotal, _deltaUp, _deltaDown]) {
      c.addListener(_changed);
    }
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    for (final c in [_targetUp, _targetDown, _targetTotal, _deltaUp, _deltaDown, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  String _modeTitle(_CalibrationMode mode) {
    final l10n = context.l10n;
    return switch (mode) {
      _CalibrationMode.targets => l10n.trafficCalByTargets,
      _CalibrationMode.total => l10n.trafficCalByTotal,
      _CalibrationMode.deltas => l10n.trafficCalByDeltas,
    };
  }

  /// 目标值输入：与预填文字相同视为未填
  static CalibrationValue _target(TextEditingController controller, String prefill) => controller.text.trim() == prefill
      ? const CalibrationAbsent()
      : TrafficText.parseCalibration(controller.text, signed: false);

  /// 当前模式下上传、下载两栏的输入（目标值或增减量）
  (CalibrationValue, CalibrationValue) get _upDown => _mode == _CalibrationMode.deltas
      ? (
          TrafficText.parseCalibration(_deltaUp.text, signed: true),
          TrafficText.parseCalibration(_deltaDown.text, signed: true),
        )
      : (_target(_targetUp, _upPrefill), _target(_targetDown, _downPrefill));

  /// 预览与主控 Calibrate 语义一致（与网页的预览计算相同）；null 表示当前输入无效或没有改动
  _Preview? get _preview {
    if (!_ledger.isServerManaged) return null;
    final effectiveUp = _ledger.effectiveUp.toDouble();
    final effectiveDown = _ledger.effectiveDown.toDouble();
    final effectiveTotal = effectiveUp + effectiveDown;
    final accumulatedUp = _ledger.accumulatedUp.toDouble();
    final accumulatedDown = _ledger.accumulatedDown.toDouble();
    var offsetUp = _ledger.offsetUp.toDouble();
    var offsetDown = _ledger.offsetDown.toDouble();
    switch (_mode) {
      case _CalibrationMode.total:
        final total = _target(_targetTotal, _totalPrefill);
        if (_ledger.quotaType != 'sum' || total is! CalibrationNumber) return null;
        final value = total.value.toDouble();
        final splitUp = effectiveTotal > 0 ? (value * effectiveUp / effectiveTotal).floorToDouble() : value;
        final splitDown = value - splitUp;
        offsetUp = splitUp - accumulatedUp;
        offsetDown = splitDown - accumulatedDown;
      case _CalibrationMode.targets:
      case _CalibrationMode.deltas:
        final isDelta = _mode == _CalibrationMode.deltas;
        final (up, down) = _upDown;
        if (up is CalibrationInvalid || down is CalibrationInvalid) return null;
        if (up is CalibrationAbsent && down is CalibrationAbsent) return null;
        if (up is CalibrationNumber) offsetUp = isDelta ? offsetUp + up.value : up.value - accumulatedUp;
        if (down is CalibrationNumber) offsetDown = isDelta ? offsetDown + down.value : down.value - accumulatedDown;
    }
    return _Preview(
      (accumulatedUp + offsetUp).clamp(0, double.infinity).toDouble(),
      (accumulatedDown + offsetDown).clamp(0, double.infinity).toDouble(),
      offsetUp,
      offsetDown,
    );
  }

  Future<void> _apply() async {
    final l10n = context.l10n;
    final client = ref.read(clientProvider);
    if (client == null) return;
    final payload = <String, dynamic>{'uuid': _ledger.uuid, 'suppress_alert': _suppressAlert};
    final note = _note.text.trim();
    if (note.isNotEmpty) payload['note'] = note;
    switch (_mode) {
      case _CalibrationMode.total:
        final total = _target(_targetTotal, _totalPrefill);
        if (total is! CalibrationNumber) {
          setState(() => _error = l10n.trafficInvalidTotal);
          return;
        }
        payload['target_total'] = total.value;
      case _CalibrationMode.targets:
      case _CalibrationMode.deltas:
        final isDelta = _mode == _CalibrationMode.deltas;
        final (up, down) = _upDown;
        if (up is CalibrationInvalid) {
          setState(() => _error = l10n.trafficInvalidUp);
          return;
        }
        if (down is CalibrationInvalid) {
          setState(() => _error = l10n.trafficInvalidDown);
          return;
        }
        if (up is CalibrationNumber) payload[isDelta ? 'delta_up' : 'target_up'] = up.value;
        if (down is CalibrationNumber) payload[isDelta ? 'delta_down' : 'target_down'] = down.value;
        if (up is! CalibrationNumber && down is! CalibrationNumber) {
          setState(() => _error = l10n.trafficFillAtLeastOne);
          return;
        }
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      await client.call('admin:calibrateClientTraffic', payload);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = l10n.trafficCalibrateFailed(e.toString()));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(String title, TextEditingController controller, String hint) => FormRow(
    title: title,
    trailing: FormRowTextField(controller: controller, hintText: hint, autocorrect: false, enableSuggestions: false),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final preview = _preview;
    return Scaffold(
      title: l10n.trafficCalibrate,
      confirmationAction: IconButtonData(
        glyph: AppGlyphs.check,
        tooltip: l10n.trafficApplyCalibration,
        isLoading: _saving,
        onPressed: _saving || preview == null ? null : _apply,
      ),
      body: SectionsView(
        banner: _error == null ? null : InlineNotice(message: _error!),
        children: [
          generateSection(
            footer: preview == null
                ? null
                : l10n.trafficCalibrationPreview(
                    TrafficText.formatBytes(preview.up),
                    TrafficText.signedBytes(preview.offsetUp),
                    TrafficText.formatBytes(preview.down),
                    TrafficText.signedBytes(preview.offsetDown),
                  ),
            items: [
              DecorationListItem(
                title: SegmentedControl<_CalibrationMode>(
                  segments: [for (final m in _modes) (m, _modeTitle(m))],
                  value: _mode,
                  onChanged: (m) => setState(() => _mode = m),
                ),
              ),
              ...switch (_mode) {
                _CalibrationMode.total => [_field(l10n.trafficActualTotal, _targetTotal, '0 B')],
                _CalibrationMode.targets => [
                  _field(l10n.trafficActualUp, _targetUp, '0 B'),
                  _field(l10n.trafficActualDown, _targetDown, '0 B'),
                ],
                _CalibrationMode.deltas => [
                  _field(l10n.trafficDeltaUp, _deltaUp, '+/- 10 GB'),
                  _field(l10n.trafficDeltaDown, _deltaDown, '+/- 10 GB'),
                ],
              },
            ],
          ),
          generateSection(
            items: [
              ListItem.toggle(
                title: Text(l10n.trafficSuppressAlert),
                value: _suppressAlert,
                onChanged: (v) => setState(() => _suppressAlert = v),
              ),
              DecorationListItem(
                title: TextField(
                  controller: _note,
                  decoration: InputDecoration.collapsed(border: const NoInputBorder(), hintText: l10n.trafficNoteHint),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
