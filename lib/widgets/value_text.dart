import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

/// A row's value at its end ("Name … devlab"), in the row's title size as
/// FlClash sets its option values. Plain trailing text takes the row's small
/// side style instead, meant for metadata such as a time.
class ValueText extends StatelessWidget {
  const ValueText(this.data, {super.key, this.style, this.maxLines = 1});

  final String data;
  final TextStyle? style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return Text(
      data,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.end,
      style: context.listTitleStyle.copyWith(color: context.colorScheme.onSurfaceVariant).merge(style),
    );
  }
}
