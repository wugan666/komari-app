import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../state/update_check.dart';
import '../../widgets/dialogs.dart';

enum _UpdateChoice { download, later, skip }

/// 新版本对话框：下载（安卓直接下载对应架构的 APK）、以后再说、跳过此版本
Future<void> showUpdateDialog(UpdateChecker checker, AppRelease release) async {
  final choice = await Dialogs.show<_UpdateChoice>(
    child: Builder(
      builder: (context) {
        final l10n = context.l10n;
        void choose(_UpdateChoice value) => Navigator.of(context).pop(value);
        final summary = release.summary;
        return AlertDialog(
          title: l10n.updateAvailableTitle(release.version),
          actions: [
            TextButton(onPressed: () => choose(_UpdateChoice.skip), child: Text(l10n.updateSkip)),
            TextButton(onPressed: () => choose(_UpdateChoice.later), child: Text(l10n.updateLater)),
            TextButton(onPressed: () => choose(_UpdateChoice.download), child: Text(l10n.updateDownload)),
          ],
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 360),
            child: SingleChildScrollView(
              child: Text(summary.isEmpty ? release.pageUrl : summary, style: AppTextStyle.footnote.of(context)),
            ),
          ),
        );
      },
    ),
  );
  switch (choice) {
    case _UpdateChoice.download:
      await Dialogs.openUrl(release.downloadUrl);
    case _UpdateChoice.skip:
      await checker.skip(release.version);
    case _UpdateChoice.later || null:
      break;
  }
}

/// 启动后检查一次（每 12 小时最多联网一次）；调试和测试时不检查
Future<void> checkForUpdateOnLaunch(UpdateChecker checker) async {
  if (kDebugMode) return;
  try {
    final info = await PackageInfo.fromPlatform();
    final release = await checker.checkIfDue(info.version);
    if (release != null) await showUpdateDialog(checker, release);
  } catch (e) {
    debugPrint('update check failed: $e');
  }
}

/// 设置 → 关于 → 检查更新
class UpdateCheckItem extends ConsumerStatefulWidget {
  const UpdateCheckItem({super.key});

  @override
  ConsumerState<UpdateCheckItem> createState() => _UpdateCheckItemState();
}

class _UpdateCheckItemState extends ConsumerState<UpdateCheckItem> {
  bool _busy = false;

  Future<void> _check() async {
    final l10n = context.l10n;
    setState(() => _busy = true);
    final checker = ref.read(updateCheckerProvider);
    final String current;
    final AppRelease? release;
    try {
      current = (await PackageInfo.fromPlatform()).version;
      release = await checker.check(current);
    } catch (e) {
      final message = e is DioException ? (e.message ?? e.type.name) : '$e';
      Dialogs.banner(l10n.updateFailed(message), level: BannerLevel.error);
      return;
    } finally {
      // 对话框打开前就停掉转圈
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    if (release == null) {
      Dialogs.success(l10n.updateLatest(current));
    } else {
      await showUpdateDialog(checker, release);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListItem(
      leading: const GlyphIcon(AppGlyphs.cloudDownload),
      title: Text(l10n.updateCheck),
      trailing: _busy ? const ActivityIndicator(size: 16) : null,
      onTap: _busy ? null : () => unawaited(_check()),
    );
  }
}
