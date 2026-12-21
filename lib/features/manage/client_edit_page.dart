import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/node.dart';
import '../../state/instances.dart';
import '../../state/nodes.dart';
import '../../util/dates.dart';
import '../panel/panel_section.dart';
import 'manage_widgets.dart';
import '../../widgets/value_text.dart';

/// 编辑节点信息 + 账单：合并网页 EditButton.tsx（名称 / 分组 / 标签 / 私有备注 / 公开备注 / 隐藏）
/// 与 BillingButton.tsx（价格 / 货币 / 计费周期 / 到期时间 / 自动续费）的字段，键名相同。
/// 保存成功后 pop(true)。
class ClientEditPage extends ConsumerStatefulWidget {
  const ClientEditPage({super.key, required this.node});

  final Node node;

  @override
  ConsumerState<ClientEditPage> createState() => _ClientEditPageState();
}

const _customCycle = 0;
const _cyclePresets = [30, 92, 184, 365, 730, 1095, 1825, -1];
const _currencies = ['¥', '\$', '€', '£', '₽', '₣', '₹', '₫', '฿'];

class _ClientEditPageState extends ConsumerState<ClientEditPage> {
  late final _name = TextEditingController(text: widget.node.name ?? '');
  late final _group = TextEditingController(text: widget.node.group);
  late final _tags = TextEditingController(text: widget.node.tags);
  late final _remark = TextEditingController(text: widget.node.remark ?? '');
  late final _publicRemark = TextEditingController(text: widget.node.publicRemark ?? '');
  late final _price = TextEditingController(text: _jsNumber(widget.node.price ?? 0));
  late final _currency = TextEditingController(
    text: (widget.node.currency ?? '').isEmpty ? '\$' : widget.node.currency,
  );
  final _customDays = TextEditingController();
  late bool _hidden = widget.node.hidden;
  late bool _autoRenewal = widget.node.autoRenewal ?? false;
  late int _cycle;
  late bool _hasExpiry;
  late YMD _expiry;
  DateTime? _originalExpiry;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final billing = widget.node.billingCycle ?? 0;
    if (_cyclePresets.contains(billing)) {
      _cycle = billing;
    } else {
      _cycle = _customCycle;
      _customDays.text = billing == 0 ? '' : '$billing';
    }
    final original = parseKomariDate(widget.node.json['expired_at']);
    _originalExpiry = original;
    _hasExpiry = original != null;
    // 网页的日期输入显示的是 UTC 日期
    _expiry = original != null ? YMD.of(original.toUtc()) : YMD.today().addMonths(1);
  }

  @override
  void dispose() {
    for (final c in [_name, _group, _tags, _remark, _publicRemark, _price, _currency, _customDays]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _jsNumber(double value) {
    if (!value.isFinite) return '0';
    if (value == value.roundToDouble() && value.abs() < 1e15) return value.toInt().toString();
    return value.toString();
  }

  String _cycleTitle(int days) {
    final l10n = context.l10n;
    return switch (days) {
      30 => l10n.manageCycleMonthly,
      92 => l10n.manageCycleQuarterly,
      184 => l10n.manageCycleHalfYear,
      365 => l10n.manageCycleYearly,
      730 => l10n.manageCycleTwoYears,
      1095 => l10n.manageCycleThreeYears,
      1825 => l10n.manageCycleFiveYears,
      -1 => l10n.manageCycleOnce,
      _ => l10n.manageCycleCustom,
    };
  }

  /// billingExpiry.ts：日期未变时不提交（保留原有时分秒）；改了日期沿用原有 UTC 时分秒，否则取 00:00:00Z；
  /// 关闭到期时间提交 null。返回 (false, _) 表示不修改。
  (bool, String?) _expiredAtPayload() {
    final original = _originalExpiry?.toUtc();
    if (!_hasExpiry) return original == null ? (false, null) : (true, null);
    final picked = _expiry;
    DateTime date;
    if (original != null) {
      if (YMD.of(original) == picked) return (false, null);
      date = DateTime.utc(
        picked.year,
        picked.month,
        picked.day,
        original.hour,
        original.minute,
        original.second,
        original.millisecond,
        original.microsecond,
      );
    } else {
      date = DateTime.utc(picked.year, picked.month, picked.day);
    }
    return (true, date.toIso8601String());
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final client = ref.read(clientProvider);
    if (client == null) return;
    final priceText = _price.text.trim();
    final price = double.tryParse(priceText.isEmpty ? '0' : priceText);
    if (price == null || !price.isFinite || !(price >= 0 || price == -1)) {
      setState(() => _error = l10n.manageInvalidPrice);
      return;
    }
    var billingCycle = _cycle;
    if (_cycle == _customCycle) {
      final text = _customDays.text.trim();
      if (text.isEmpty) {
        billingCycle = 30;
      } else {
        final value = int.tryParse(text);
        if (value == null) {
          setState(() => _error = l10n.manageInvalidCycle);
          return;
        }
        billingCycle = value;
      }
    }
    final currency = _currency.text.trim();
    final payload = <String, dynamic>{
      'uuid': widget.node.uuid,
      'name': _name.text,
      'remark': _remark.text,
      'public_remark': _publicRemark.text,
      'group': _group.text,
      'tags': _tags.text,
      'hidden': _hidden,
      'price': price,
      'billing_cycle': billingCycle,
      'currency': currency.isEmpty ? '\$' : currency,
      'auto_renewal': _autoRenewal,
    };
    final (changeExpiry, expiredAt) = _expiredAtPayload();
    if (changeExpiry) payload['expired_at'] = expiredAt;
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      await client.call('admin:editClient', payload);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickExpiry() async {
    final picked = await pickDate(context, title: context.l10n.manageExpiry, initial: _expiry);
    if (picked != null && mounted) setState(() => _expiry = picked);
  }

  Widget _multiline(TextEditingController controller, String hint) => DecorationListItem(
    title: TextField(
      controller: controller,
      minLines: 2,
      maxLines: 6,
      keyboardType: TextInputType.multiline,
      decoration: InputDecoration.collapsed(border: const NoInputBorder(), hintText: hint),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final groups = ref.watch(nodesProvider.select((s) => s.groups));
    final client = ref.watch(clientProvider);
    return Scaffold(
      title: l10n.manageEditInfo,
      confirmationAction: IconButtonData(
        glyph: AppGlyphs.check,
        tooltip: l10n.save,
        isLoading: _saving,
        onPressed: _saving ? null : _save,
      ),
      body: SectionsView(
        banner: _error == null ? null : InlineNotice(message: _error!),
        children: [
          generateSection(
            title: l10n.manageBasicInfo,
            items: [
              FormRow(
                title: l10n.manageFieldName,
                trailing: FormRowTextField(controller: _name, hintText: l10n.manageFieldNameHint),
              ),
              FormRow(
                title: l10n.manageFieldGroup,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: FormRowTextField(controller: _group, hintText: l10n.manageFieldGroup),
                    ),
                    // The panel's groups: a typo would start a new one.
                    if (groups.isNotEmpty)
                      PopupAnchor(
                        targetBuilder: (open) => MinIconButtonTheme(
                          child: IconButton(
                            tooltip: l10n.manageFieldGroup,
                            icon: const GlyphIcon(AppGlyphs.picker),
                            onPressed: open,
                          ),
                        ),
                        popupBuilder: (_) => PopupMenu(
                          items: [
                            for (final group in groups)
                              PopupMenuItem(
                                label: group,
                                checked: _group.text.trim() == group,
                                onPressed: () => setState(() => _group.text = group),
                              ),
                            PopupMenuItem(
                              label: l10n.nodesUngrouped,
                              section: const PopupMenuSection(),
                              checked: _group.text.trim().isEmpty,
                              onPressed: () => setState(() => _group.text = ''),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              FormRow(
                title: l10n.manageFieldTags,
                trailing: FormRowTextField(controller: _tags, hintText: l10n.manageFieldTags, autocorrect: false),
              ),
            ],
          ),
          generateSection(
            footer: l10n.manageTagsFooter,
            items: [
              ListItem.toggle(
                title: Text(l10n.manageHiddenNode),
                value: _hidden,
                onChanged: (v) => setState(() => _hidden = v),
              ),
            ],
          ),
          if (client != null)
            generateSection(
              title: l10n.panelOfflineAlerts,
              items: [OfflineAlertTile(client: client, uuid: widget.node.uuid, name: widget.node.displayName)],
            ),
          generateSection(title: l10n.managePrivateRemark, items: [_multiline(_remark, l10n.managePrivateRemarkHint)]),
          generateSection(
            title: l10n.managePublicRemark,
            items: [_multiline(_publicRemark, l10n.managePublicRemarkHint)],
          ),
          generateSection(
            title: l10n.manageBilling,
            footer: l10n.manageBillingFooter,
            items: [
              FormRow(
                title: l10n.managePrice,
                trailing: FormRowTextField(
                  controller: _price,
                  hintText: '0',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                ),
              ),
              FormRow(
                title: l10n.manageCurrency,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: FormRowTextField(controller: _currency, hintText: '\$'),
                    ),
                    PopupAnchor(
                      targetBuilder: (open) => MinIconButtonTheme(
                        child: IconButton(
                          tooltip: l10n.manageCurrency,
                          icon: const GlyphIcon(AppGlyphs.picker),
                          onPressed: open,
                        ),
                      ),
                      popupBuilder: (_) => PopupMenu(
                        items: [
                          for (final symbol in _currencies)
                            PopupMenuItem(
                              label: symbol,
                              checked: _currency.text.trim() == symbol,
                              onPressed: () => setState(() => _currency.text = symbol),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              ListItem<int>.options(
                title: Text(l10n.manageBillingCycle),
                options: const [..._cyclePresets, _customCycle],
                value: _cycle,
                textBuilder: _cycleTitle,
                onChanged: (v) => setState(() => _cycle = v),
              ),
              if (_cycle == _customCycle)
                FormRow(
                  title: l10n.manageCycleDays,
                  trailing: FormRowTextField(
                    controller: _customDays,
                    hintText: '30',
                    keyboardType: const TextInputType.numberWithOptions(signed: true),
                  ),
                ),
            ],
          ),
          generateSection(
            footer: l10n.manageAutoRenewalFooter,
            items: [
              ListItem.toggle(
                title: Text(l10n.manageSetExpiry),
                value: _hasExpiry,
                onChanged: (v) => setState(() => _hasExpiry = v),
              ),
              if (_hasExpiry)
                ListItem(title: Text(l10n.manageExpiry), trailing: ValueText(_expiry.toString()), onTap: _pickExpiry),
              if (_hasExpiry)
                ActionRow(
                  label: l10n.manageSetLongTerm,
                  onPressed: () => setState(() => _expiry = YMD.today().addYears(200)),
                ),
              ListItem.toggle(
                title: Text(l10n.manageAutoRenewal),
                value: _autoRenewal,
                onChanged: (v) => setState(() => _autoRenewal = v),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
