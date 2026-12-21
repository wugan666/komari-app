import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';

/// 对话框、横幅提示。改编自 FlClash lib/common/dialog.dart（GPL-3.0）。
abstract final class Dialogs {
  static BuildContext get _context {
    var context = FocusManager.instance.primaryFocus?.context;
    while (context != null) {
      final route = ModalRoute.of(context);
      if (route is AlertHostRoute) {
        final host = route.navigator;
        if (host != null && host.mounted) return host.context;
        break;
      }
      context = route?.navigator?.context;
    }
    return rootNavigatorKey.currentContext!;
  }

  static Future<T?> show<T>({required Widget child, BuildContext? context, bool dismissible = true}) =>
      showFloatingDialog<T>(context: context ?? _context, child: child, dismissible: dismissible);

  /// 确认对话框：确定返回 true
  static Future<bool> confirm({
    required String message,
    String? title,
    String? confirmText,
    bool destructive = false,
    BuildContext? context,
  }) async {
    final result = await show<bool>(
      context: context,
      child: Builder(
        builder: (context) {
          final l10n = context.l10n;
          return AlertDialog(
            title: title ?? l10n.confirmDelete,
            destructive: destructive,
            actions: [
              TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
              TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(confirmText ?? l10n.ok)),
            ],
            child: SelectableText(message),
          );
        },
      ),
    );
    return result == true;
  }

  /// 只有一个“确定”按钮的提示
  static Future<void> alert({required String message, String? title, BuildContext? context}) => show<void>(
    context: context,
    child: Builder(
      builder: (context) {
        final l10n = context.l10n;
        return AlertDialog(
          title: title ?? l10n.errorTitle,
          actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.ok))],
          child: SelectableText(message),
        );
      },
    ),
  );

  /// 单行输入框；取消返回 null
  static Future<String?> input({
    required String title,
    String value = '',
    String? label,
    String? hint,
    bool obscure = false,
    TextInputType? keyboardType,
    FormFieldValidator<String>? validator,
    BuildContext? context,
  }) => show<String>(
    context: context,
    child: InputDialog(
      title: title,
      value: value,
      labelText: label,
      hintText: hint,
      obscureText: obscure,
      keyboardType: keyboardType,
      validator: validator,
    ),
  );

  /// 顶部横幅
  static void banner(String text, {BannerLevel level = BannerLevel.info, VoidCallback? onTap}) {
    if (text.isEmpty) return;
    final context = rootNavigatorKey.currentContext;
    if (context == null) return;
    BannerHost.maybeOf(context)?.show(text, level: level, onTap: onTap);
  }

  static void error(Object error) => banner(error.toString(), level: BannerLevel.error);

  static void success(String text) => banner(text, level: BannerLevel.success);

  static Future<void> copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    final context = rootNavigatorKey.currentContext;
    if (context != null && context.mounted) banner(context.l10n.copied, level: BannerLevel.success);
  }

  static Future<void> openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) unawaited(launchUrl(uri, mode: LaunchMode.externalApplication));
  }
}
