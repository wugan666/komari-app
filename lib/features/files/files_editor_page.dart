import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../util/format.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/status.dart';
import 'files_api.dart';
import 'files_widgets.dart';

/// 小文本文件（≤ 1 MB、UTF-8、不含 NUL）的查看与编辑：admin:fileRead 读取，admin:fileWrite 保存。
/// 移植自 FilesEditorView.swift。
class FilesEditorPage extends StatefulWidget {
  const FilesEditorPage({super.key, required this.api, required this.path, required this.name, this.knownSize});

  final FilesApi api;
  final String path;
  final String name;
  final int? knownSize;

  @override
  State<FilesEditorPage> createState() => _FilesEditorPageState();
}

class _FilesEditorPageState extends State<FilesEditorPage> {
  final _text = TextEditingController();
  String _original = '';
  bool _loading = true;
  Object? _error;
  bool _saving = false;
  bool _saved = false;

  bool get _dirty => !_loading && _error == null && _text.text != _original;

  @override
  void initState() {
    super.initState();
    _text.addListener(_onChanged);
    unawaited(_load());
  }

  @override
  void dispose() {
    _text.removeListener(_onChanged);
    _text.dispose();
    super.dispose();
  }

  /// 保存按钮、未保存标记与字节数都随输入变化
  void _onChanged() {
    if (!_loading && mounted) setState(() {});
  }

  Future<void> _load() async {
    final known = widget.knownSize;
    if (known != null && known > FilesApi.maxEditableBytes) {
      setState(() {
        _loading = false;
        _error = const FilesException(FilesErrorKind.tooLarge);
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final content = await widget.api.readText(widget.path);
      if (!mounted) return;
      _original = content;
      _text.text = content;
      setState(() => _loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e;
      });
    }
  }

  Future<void> _save() async {
    if (!_dirty || _saving) return;
    final snapshot = _text.text;
    setState(() => _saving = true);
    try {
      await widget.api.write(widget.path, snapshot);
      if (!mounted) return;
      _original = snapshot;
      _saved = true;
    } catch (e) {
      if (mounted) {
        await Dialogs.alert(title: context.l10n.filesSaveFailed, message: filesErrorText(context.l10n, e));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _confirmDiscard(BuildContext context) => Dialogs.confirm(
        title: context.l10n.filesDiscardTitle,
        message: context.l10n.filesDiscardMessage,
        confirmText: context.l10n.filesDiscard,
        destructive: true,
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopGuard(
      onPop: _dirty ? _confirmDiscard : null,
      child: Scaffold(
        title: widget.name,
        confirmationAction: _error == null && !_loading
            ? IconButtonData(
                glyph: AppGlyphs.check,
                tooltip: l10n.save,
                isLoading: _saving,
                onPressed: _dirty && !_saving ? _save : null,
              )
            : null,
        body: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final l10n = context.l10n;
    if (_loading) return const LoadingView();
    final error = _error;
    if (error != null) {
      return EmptyView(
        label: l10n.filesCannotOpen,
        description: filesErrorText(l10n, error),
        illustration: NullStatusIllustration.profile,
        action: error is FilesException ? null : FilledButton(onPressed: _load, child: Text(l10n.retry)),
      );
    }
    final scheme = context.colorScheme;
    final status = AppTextStyle.caption1.of(context).toTabular.copyWith(color: scheme.onSurfaceVariant);
    return Padding(
      padding: context.listInsets.page(top: context.contentTopPadding, bottom: 8 + context.bottomInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Expanded(
            child: FilledInputTheme(
              borderRadius: AppRadius.xl,
              contentPadding: const EdgeInsets.all(14),
              child: TextField(
                controller: _text,
                expands: true,
                maxLines: null,
                readOnly: _saving,
                textAlignVertical: TextAlignVertical.top,
                keyboardType: TextInputType.multiline,
                autocorrect: false,
                enableSuggestions: false,
                enableIMEPersonalizedLearning: false,
                smartDashesType: SmartDashesType.disabled,
                smartQuotesType: SmartQuotesType.disabled,
                style: filesMono(AppTextStyle.footnote.of(context)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              spacing: 10,
              children: [
                Text(Format.bytes(_byteLength(_text.text)), style: status),
                if (_dirty)
                  Text(l10n.filesUnsaved, style: status.copyWith(color: scheme.warning))
                else if (_saved)
                  Text(l10n.filesSaved, style: status.copyWith(color: scheme.success)),
                const Spacer(),
                Text('UTF-8', style: status),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// UTF-8 字节数（不分配新的字节数组）
  static int _byteLength(String text) {
    var count = 0;
    for (final rune in text.runes) {
      count += rune < 0x80
          ? 1
          : rune < 0x800
              ? 2
              : rune < 0x10000
                  ? 3
                  : 4;
    }
    return count;
  }
}
