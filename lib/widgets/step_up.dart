import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

import '../api/komari_client.dart';
import '../api/komari_exception.dart';
import '../l10n/l10n.dart';
import 'dialogs.dart';

/// 2FA 二次验证弹窗，注册为 [KomariClient.stepUpHandler]。
///
/// 主控（3.3.4 起）要求文件修改、开始上传等敏感操作先完成二次验证，
/// 验证后约 5 分钟内不再询问。同时发起的多个请求共用一个弹窗。
Future<bool>? _pending;

Future<bool> promptStepUp(KomariClient client) {
  final pending = _pending;
  if (pending != null) return pending;
  final next = _prompt(client);
  _pending = next;
  next.whenComplete(() {
    if (identical(_pending, next)) _pending = null;
  });
  return next;
}

Future<bool> _prompt(KomariClient client) async {
  final context = rootNavigatorKey.currentContext;
  if (context == null || !context.mounted) return false;
  final l10n = context.l10n;
  var invalid = false;
  while (true) {
    final input = await Dialogs.input(
      title: invalid ? l10n.stepUpInvalid : l10n.stepUpTitle,
      hint: l10n.stepUpHint,
      keyboardType: TextInputType.number,
    );
    final code = input?.trim() ?? '';
    if (code.isEmpty) return false;
    try {
      await client.verifyStepUp(code);
      return true;
    } on KomariException catch (e) {
      // 验证码错误时再问一次；限流、断网等其他错误直接提示并放弃
      if (!e.isUnauthorized && !e.isStepUpRequired && e.code != 400) {
        Dialogs.error(e);
        return false;
      }
      invalid = true;
    }
  }
}
