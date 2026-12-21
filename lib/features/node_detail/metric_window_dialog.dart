import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/metrics.dart';
import '../../widgets/dialogs.dart';
import '../manage/manage_widgets.dart' show YMD, pickDate;

/// Asks for a custom window of history, a date and a time at each end, and
/// cuts it to what the panel keeps ([retention] back from now). Null when
/// cancelled.
Future<MetricWindow?> pickMetricWindow({required MetricWindow initial, Duration? retention}) =>
    Dialogs.show<MetricWindow>(
      child: _MetricWindowDialog(initial: initial, retention: retention),
    );

/// The time of day typed as H:mm or HH:mm on [day]; null if it isn't one.
DateTime? metricWindowTime(YMD day, String text) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(text.trim());
  if (match == null) return null;
  final hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  if (hour > 23 || minute > 59) return null;
  return DateTime(day.year, day.month, day.day, hour, minute);
}

class _MetricWindowDialog extends StatefulWidget {
  const _MetricWindowDialog({required this.initial, required this.retention});

  final MetricWindow initial;
  final Duration? retention;

  @override
  State<_MetricWindowDialog> createState() => _MetricWindowDialogState();
}

class _MetricWindowDialogState extends State<_MetricWindowDialog> {
  static final _clock = DateFormat('HH:mm');

  late YMD _startDay = YMD.of(widget.initial.start);
  late YMD _endDay = YMD.of(widget.initial.end);
  late final _startDate = TextEditingController(text: _startDay.toString());
  late final _endDate = TextEditingController(text: _endDay.toString());
  late final _startTime = TextEditingController(text: _clock.format(widget.initial.start));
  late final _endTime = TextEditingController(text: _clock.format(widget.initial.end));
  String? _error;

  @override
  void dispose() {
    _startDate.dispose();
    _endDate.dispose();
    _startTime.dispose();
    _endTime.dispose();
    super.dispose();
  }

  Future<void> _pickDay({required bool start}) async {
    final l10n = context.l10n;
    final picked = await pickDate(
      context,
      title: start ? l10n.detailRangeStart : l10n.detailRangeEnd,
      initial: start ? _startDay : _endDay,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (start) {
        _startDay = picked;
        _startDate.text = picked.toString();
      } else {
        _endDay = picked;
        _endDate.text = picked.toString();
      }
      _error = null;
    });
  }

  void _apply() {
    final l10n = context.l10n;
    final start = metricWindowTime(_startDay, _startTime.text);
    final end = metricWindowTime(_endDay, _endTime.text);
    String? error;
    MetricWindow? window;
    if (start == null || end == null) {
      error = l10n.detailRangeTimeInvalid;
    } else if (!end.isAfter(start)) {
      error = l10n.detailRangeInvalid;
    } else {
      window = MetricWindow.capped(start, end, now: DateTime.now(), retention: widget.retention);
      if (window == null) error = l10n.detailRangeOutside;
    }
    if (window == null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(window);
  }

  Widget _row({
    required String label,
    required TextEditingController date,
    required TextEditingController time,
    required bool start,
  }) {
    final style = AppTextStyle.footnote.of(context).copyWith(color: context.colorScheme.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(label, style: style),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: TextField(
                controller: date,
                readOnly: true,
                onTap: () => _pickDay(start: start),
                decoration: const InputDecoration(hintText: 'YYYY-MM-DD'),
              ),
            ),
            SizedBox(
              width: 84,
              child: TextField(
                controller: time,
                keyboardType: TextInputType.datetime,
                textAlign: TextAlign.center,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[0-9:]')),
                  LengthLimitingTextInputFormatter(5),
                ],
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onSubmitted: (_) => _apply(),
                decoration: const InputDecoration(hintText: 'HH:mm'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final days = widget.retention?.inDays;
    final error = _error;
    final caption = AppTextStyle.footnote.of(context).copyWith(color: context.colorScheme.onSurfaceVariant);
    return AlertDialog(
      title: l10n.detailRangeCustom,
      hasFields: true,
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        TextButton(onPressed: _apply, child: Text(l10n.detailRangeApply)),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          _row(label: l10n.detailRangeStart, date: _startDate, time: _startTime, start: true),
          _row(label: l10n.detailRangeEnd, date: _endDate, time: _endTime, start: false),
          if (days != null && days > 0) Text(l10n.detailRangeRetention(days), style: caption),
          if (error != null) Text(error, style: caption.copyWith(color: context.colorScheme.error)),
        ],
      ),
    );
  }
}
