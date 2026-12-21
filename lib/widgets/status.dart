import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

import '../flclash/ui/null_status_illustration.dart';
import '../l10n/l10n.dart';

/// 首次加载时的转圈
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => const Center(child: ActivityIndicator());
}

/// 出错页：错误信息 + 重试按钮
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => NullStatus(
    illustration: NullStatusIllustration.error,
    label: context.l10n.errorTitle,
    description: error.toString(),
    action: onRetry == null ? null : FilledButton(onPressed: onRetry, child: Text(context.l10n.retry)),
  );
}

/// 空列表
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    this.label,
    this.description,
    this.illustration = NullStatusIllustration.data,
    this.action,
  });

  final String? label;
  final String? description;
  final Illustration illustration;
  final Widget? action;

  @override
  Widget build(BuildContext context) => NullStatus(
    illustration: illustration,
    label: label ?? context.l10n.noData,
    description: description,
    action: action,
  );
}
