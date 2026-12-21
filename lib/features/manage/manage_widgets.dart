import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../widgets/dialogs.dart';

/// 管理 / 流量 / 回程页面共用的小组件。

/// generateSection 的扩展版：标题可带说明（caption）和右侧附注（trailing）。
Widget detailSection({
  String? title,
  String? caption,
  Widget? trailing,
  required List<Widget> items,
  String? footer,
}) {
  return Column(
    children: [
      if (items.isNotEmpty)
        if (title != null)
          ListHeader(title: title, caption: caption, trailing: trailing)
        else
          const ListSectionGap(),
      generateGroup(items),
      if (items.isNotEmpty && footer != null) ListFooter(text: footer),
    ],
  );
}

/// 在线状态圆点
class OnlineDot extends StatelessWidget {
  const OnlineDot({super.key, required this.online, this.size = 8});

  final bool online;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = online ? context.colorScheme.success : context.colorScheme.onSurfaceVariant.opacity38;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// 小胶囊标签（分组、类型、状态）
class ManageBadge extends StatelessWidget {
  const ManageBadge(this.label, {super.key, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tone = color ?? context.colorScheme.primary;
    return TonalChip(label: label, color: tone.opacity15, foregroundColor: tone);
  }
}

/// 页内的提示 / 错误横条（放在 SectionsView 的 banner 或列表里）
class InlineNotice extends StatelessWidget {
  const InlineNotice({super.key, required this.message, this.level = BannerLevel.error, this.padding});

  final String message;
  final BannerLevel level;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final (Color fill, Color ink, Glyph glyph) = switch (level) {
      BannerLevel.error => (scheme.errorContainer, scheme.onErrorContainer, AppGlyphs.error),
      BannerLevel.warning => (scheme.warningContainer, scheme.onWarningContainer, AppGlyphs.warning),
      BannerLevel.success => (scheme.successContainer, scheme.onSuccessContainer, AppGlyphs.checkCircle),
      _ => (scheme.surfaceContainerHigh, scheme.onSurface, AppGlyphs.info),
    };
    return Padding(
      padding: padding ?? const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: ShapeDecoration(color: fill, shape: AppShape.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              GlyphIcon(glyph, size: 18, color: ink),
              Expanded(
                child: SelectableText(message, style: AppTextStyle.footnote.of(context).copyWith(color: ink)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 列表里的说明文字行（灰色小字）
class CaptionRow extends StatelessWidget {
  const CaptionRow(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => DecorationListItem(
        title: Text(
          text,
          style: AppTextStyle.footnote.of(context).copyWith(color: color ?? context.colorScheme.onSurfaceVariant),
        ),
      );
}

/// 一行里像按钮一样的操作（强调色文字，可选危险色）
class ActionRow extends StatelessWidget {
  const ActionRow({super.key, required this.label, this.glyph, this.onPressed, this.destructive = false});

  final String label;
  final Glyph? glyph;
  final VoidCallback? onPressed;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    var color = destructive ? scheme.error : scheme.primary;
    if (onPressed == null) color = color.opacity38;
    return DecorationListItem(
      leading: glyph == null ? null : GlyphIcon(glyph!, color: color),
      title: Text(label, style: TextStyle(color: color)),
      onPressed: onPressed,
    );
  }
}

/// 只有年月日的日期（不带时区），日期选择器与表单都用它
@immutable
class YMD {
  const YMD(this.year, this.month, this.day);

  factory YMD.of(DateTime date) => YMD(date.year, date.month, date.day);

  factory YMD.today() => YMD.of(DateTime.now());

  /// YYYY-MM-DD；格式不对返回 null
  static YMD? tryParse(String text) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text.trim());
    if (match == null) return null;
    final y = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    final d = int.parse(match.group(3)!);
    if (m < 1 || m > 12 || d < 1 || d > daysInMonth(y, m)) return null;
    return YMD(y, m, d);
  }

  final int year;
  final int month;
  final int day;

  static int daysInMonth(int year, int month) => DateTime.utc(year, month + 1, 0).day;

  YMD addMonths(int months) {
    final total = year * 12 + (month - 1) + months;
    final y = total ~/ 12;
    final m = total % 12 + 1;
    return YMD(y, m, day.clamp(1, daysInMonth(y, m)));
  }

  YMD addYears(int years) => addMonths(years * 12);

  DateTime get local => DateTime(year, month, day);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) => other is YMD && other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);
}

/// 日期选择对话框（没有 Material 的 showDatePicker，这里自己画一个月历）
Future<YMD?> pickDate(BuildContext context, {required String title, YMD? initial}) =>
    Dialogs.show<YMD>(child: _DatePickerDialog(title: title, initial: initial ?? YMD.today()));

class _DatePickerDialog extends StatefulWidget {
  const _DatePickerDialog({required this.title, required this.initial});

  final String title;
  final YMD initial;

  @override
  State<_DatePickerDialog> createState() => _DatePickerDialogState();
}

class _DatePickerDialogState extends State<_DatePickerDialog> {
  late YMD _selected = widget.initial;
  late int _year = widget.initial.year;
  late int _month = widget.initial.month;

  void _shift(int months) {
    final next = YMD(_year, _month, 1).addMonths(months);
    setState(() {
      _year = next.year;
      _month = next.month;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final weekdays = l10n.manageWeekdays.split(' ');
    final first = DateTime.utc(_year, _month, 1);
    final leading = first.weekday % 7; // 周日开头
    final days = YMD.daysInMonth(_year, _month);
    final today = YMD.today();
    final cells = <Widget>[];
    for (var i = 0; i < leading; i++) {
      cells.add(const SizedBox.shrink());
    }
    for (var d = 1; d <= days; d++) {
      final date = YMD(_year, _month, d);
      final selected = date == _selected;
      final isToday = date == today;
      cells.add(GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _selected = date),
        child: Center(
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? scheme.primary : null,
              border: isToday && !selected ? Border.all(color: scheme.primary) : null,
            ),
            child: Text(
              '$d',
              style: AppTextStyle.subheadline.of(context, emphasized: selected || isToday).copyWith(
                    color: selected ? scheme.onPrimary : (isToday ? scheme.primary : scheme.onSurface),
                  ),
            ),
          ),
        ),
      ));
    }
    Widget nav(Glyph glyph, String tooltip, int months) => MinIconButtonTheme(
          child: IconButton(tooltip: tooltip, icon: GlyphIcon(glyph), onPressed: () => _shift(months)),
        );
    return AlertDialog(
      title: widget.title,
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        TextButton(onPressed: () => Navigator.of(context).pop(_selected), child: Text(l10n.ok)),
      ],
      child: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              nav(AppGlyphs.chevronBack, l10n.managePrevYear, -12),
              nav(AppGlyphs.chevronBack, l10n.managePrevMonth, -1),
              Expanded(
                child: Text(
                  DateFormat('yyyy-MM').format(DateTime(_year, _month)),
                  textAlign: TextAlign.center,
                  style: AppTextStyle.headline.of(context),
                ),
              ),
              nav(AppGlyphs.chevronForward, l10n.manageNextMonth, 1),
              nav(AppGlyphs.chevronForward, l10n.manageNextYear, 12),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              for (final w in weekdays)
                Expanded(
                  child: Text(
                    w,
                    textAlign: TextAlign.center,
                    style: AppTextStyle.caption1.of(context).copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
            ]),
            const SizedBox(height: 4),
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.1,
              children: cells,
            ),
            const SizedBox(height: 4),
            Text(_selected.toString(), style: AppTextStyle.footnote.of(context).copyWith(color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
