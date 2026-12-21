import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../util/format.dart';
import '../../widgets/dialogs.dart';
import 'files_api.dart';
import 'files_controller.dart';

/// 等宽字体：iOS 用 Menlo，Android 回退到系统 monospace
TextStyle filesMono(TextStyle base) =>
    base.copyWith(fontFamily: 'Menlo', fontFamilyFallback: const ['monospace', 'Courier']);

/// 本功能错误的本地化文字
String filesErrorText(AppLocalizations l10n, Object error) {
  if (error is FilesException) {
    return switch (error.kind) {
      FilesErrorKind.tooLarge => l10n.filesErrorTooLarge,
      FilesErrorKind.binary => l10n.filesErrorBinary,
      FilesErrorKind.notUtf8 => l10n.filesErrorNotUtf8,
      FilesErrorKind.invalidResponse => l10n.filesErrorInvalidResponse,
      FilesErrorKind.readFailed => l10n.filesErrorReadFailed,
      FilesErrorKind.invalidName => l10n.filesErrorInvalidName,
      FilesErrorKind.exists => l10n.filesErrorExists,
      FilesErrorKind.sameLocation => l10n.filesErrorSameLocation,
      FilesErrorKind.invalidMode => l10n.filesErrorInvalidMode,
      FilesErrorKind.ownerRequired => l10n.filesErrorOwnerRequired,
      FilesErrorKind.transferBusy => l10n.filesErrorTransferBusy,
    };
  }
  if (error is FilesUploadError) return '${error.name}：${filesErrorText(l10n, error.error)}';
  return error.toString();
}

// 文件夹、文件图标（AppGlyphs 里没有，按同样的 24 格网格画）
const _folderGlyph = Glyph([
  GlyphPolyline([
    GlyphVertex(3, 5.5, 2.2),
    GlyphVertex(9.4, 5.5, 1.2),
    GlyphVertex(11.6, 7.8, 1.2),
    GlyphVertex(21, 7.8, 2.2),
    GlyphVertex(21, 19, 2.2),
    GlyphVertex(3, 19, 2.2),
  ], closed: true),
  GlyphPolyline([
    GlyphVertex(3.2, 11),
    GlyphVertex(20.8, 11),
  ], role: GlyphRole.detail),
]);

const _fileGlyph = Glyph([
  GlyphPolyline([
    GlyphVertex(5, 3, 2.5),
    GlyphVertex(13.5, 3, 1),
    GlyphVertex(19, 8.5, 1),
    GlyphVertex(19, 21, 2.5),
    GlyphVertex(5, 21, 2.5),
  ], closed: true),
  GlyphPolyline([
    GlyphVertex(13.5, 3.2),
    GlyphVertex(13.5, 8.5, 1.5),
    GlyphVertex(18.8, 8.5),
  ], role: GlyphRole.detail),
]);

/// 按扩展名选图标与颜色（对照 Swift 版 FilesIconStyle）
(Glyph, Color) filesIconStyle(
  BuildContext context, {
  required String name,
  required bool isDirectory,
  bool isSymlink = false,
}) {
  final scheme = context.colorScheme;
  if (isDirectory) return (_folderGlyph, scheme.primary);
  final dot = name.lastIndexOf('.');
  final ext = dot > 0 ? name.substring(dot + 1).toLowerCase() : '';
  final secondary = scheme.onSurfaceVariant;
  return switch (ext) {
    'txt' || 'md' || 'log' || 'csv' || 'rst' => (AppGlyphs.profiles, secondary),
    'conf' || 'cfg' || 'ini' || 'toml' || 'yaml' || 'yml' || 'json' || 'xml' || 'env' || 'service' || 'properties' =>
      (AppGlyphs.settings, secondary),
    'sh' || 'bash' || 'zsh' || 'fish' || 'py' || 'js' || 'ts' || 'go' || 'rs' || 'c' || 'h' || 'cpp' || 'hpp' || 'java' ||
    'rb' || 'php' || 'swift' || 'lua' || 'pl' || 'kt' || 'dart' =>
      (AppGlyphs.code, const Color(0xFFAF52DE)),
    'png' || 'jpg' || 'jpeg' || 'gif' || 'webp' || 'bmp' || 'svg' || 'heic' || 'ico' || 'avif' || 'tif' || 'tiff' =>
      (AppGlyphs.photos, const Color(0xFFFF2D55)),
    'mp4' || 'mkv' || 'mov' || 'avi' || 'webm' || 'flv' || 'm4v' => (AppGlyphs.camera, const Color(0xFF5856D6)),
    'mp3' || 'wav' || 'flac' || 'ogg' || 'm4a' || 'aac' => (_fileGlyph, const Color(0xFFFF9500)),
    'zip' || 'tar' || 'gz' || 'tgz' || 'xz' || 'bz2' || '7z' || 'rar' || 'zst' || 'deb' || 'rpm' =>
      (AppGlyphs.resourceBox, const Color(0xFFA2845E)),
    'pdf' => (AppGlyphs.profiles, const Color(0xFFFF3B30)),
    'pem' || 'key' || 'crt' || 'cer' || 'pub' => (AppGlyphs.key, const Color(0xFFE0A800)),
    'db' || 'sqlite' || 'sql' => (AppGlyphs.resources, const Color(0xFF30B0C7)),
    _ => (isSymlink ? AppGlyphs.link : _fileGlyph, secondary),
  };
}

class _FilesIcon extends StatelessWidget {
  const _FilesIcon({required this.glyph, required this.color, this.symlink = false});

  final Glyph glyph;
  final Color color;
  final bool symlink;

  @override
  Widget build(BuildContext context) {
    final icon = GlyphIcon(glyph, color: color);
    if (!symlink) return icon;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        PositionedDirectional(
          end: -4,
          bottom: -4,
          child: GlyphIcon(AppGlyphs.link, size: 12, color: context.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// 目录中的一行
class FilesEntryRow extends StatelessWidget {
  const FilesEntryRow({
    super.key,
    required this.entry,
    required this.selecting,
    required this.selected,
    required this.onTap,
    required this.onToggle,
    required this.menuBuilder,
  });

  final FilesEntry entry;
  final bool selecting;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  final List<PopupMenuItem> Function(BuildContext context) menuBuilder;

  @override
  Widget build(BuildContext context) {
    final (glyph, color) = filesIconStyle(
      context,
      name: entry.displayName,
      isDirectory: entry.isDirectory,
      isSymlink: entry.isSymlink,
    );
    final leading = _FilesIcon(glyph: glyph, color: color, symlink: entry.isSymlink);
    final title = Text(entry.displayName, maxLines: 1, overflow: TextOverflow.ellipsis);
    final subtitle = _subtitle(context);
    final Widget row = selecting
        ? SelectedDecorationListItem(
            isSelected: selected,
            isEditing: true,
            onSelected: onToggle,
            onPressed: onToggle,
            leading: leading,
            title: title,
            subtitle: subtitle,
          )
        : DecorationListItem(
            leading: leading,
            useItemIcon: true,
            title: title,
            subtitle: subtitle,
            trailing: entry.isDirectory ? const GlyphIcon(Glyphs.chevronForward) : null,
            onPressed: onTap,
          );
    return ContextMenuRegion(menuBuilder: selecting ? null : menuBuilder, child: row);
  }

  Widget? _subtitle(BuildContext context) {
    final modified = entry.modifiedAt;
    final first = [
      if (!entry.isDirectory) Format.bytes(entry.byteSize),
      if (modified != null) Format.dateTime(modified),
    ];
    final mode = entry.mode;
    final ownership = entry.ownership;
    final target = entry.target;
    final second = [
      if (mode != null && mode.isNotEmpty) mode,
      ?ownership,
      if (entry.isSymlink && target != null && target.isNotEmpty) '→ $target',
    ];
    if (first.isEmpty && second.isEmpty) return null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (first.isNotEmpty) Text(first.join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis),
        if (second.isNotEmpty)
          Text(
            second.join('  '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: filesMono(AppTextStyle.caption2.of(context)).copyWith(color: context.colorScheme.onSurfaceVariant),
          ),
      ],
    );
  }
}

/// 递归搜索的一条结果
class FilesSearchRow extends StatelessWidget {
  const FilesSearchRow({super.key, required this.match, required this.root, required this.onTap, required this.menuBuilder});

  final FilesSearchMatch match;
  final String root;
  final VoidCallback onTap;
  final List<PopupMenuItem> Function(BuildContext context) menuBuilder;

  @override
  Widget build(BuildContext context) {
    final name = FilesPath.basename(match.path);
    final (glyph, color) = filesIconStyle(context, name: name, isDirectory: match.isDirectory);
    final line = match.line;
    final text = match.text?.trim() ?? '';
    final secondary = context.colorScheme.onSurfaceVariant;
    return ContextMenuRegion(
      menuBuilder: menuBuilder,
      child: DecorationListItem(
        leading: GlyphIcon(glyph, color: color),
        useItemIcon: true,
        title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(FilesPath.relative(match.path, root), maxLines: 1, overflow: TextOverflow.ellipsis),
            if (line != null && line > 0 && text.isNotEmpty)
              Text(
                '$line: $text',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: filesMono(AppTextStyle.caption1.of(context)).copyWith(color: secondary),
              ),
          ],
        ),
        onPressed: onTap,
      ),
    );
  }
}

/// 面包屑：可横向滚动，自动滚到当前目录
class FilesBreadcrumbBar extends StatefulWidget {
  const FilesBreadcrumbBar({super.key, required this.path, required this.onSelect});

  final String path;
  final ValueChanged<String> onSelect;

  @override
  State<FilesBreadcrumbBar> createState() => _FilesBreadcrumbBarState();
}

class _FilesBreadcrumbBarState extends State<FilesBreadcrumbBar> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollToEnd();
  }

  @override
  void didUpdateWidget(FilesBreadcrumbBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final current = FilesPath.normalize(widget.path);
    final crumbs = FilesPath.crumbs(widget.path);
    final style = AppTextStyle.subheadline.of(context);
    final margin = context.listInsets.margin;
    return SizedBox(
      height: 40,
      child: ListView.separated(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: margin),
        itemCount: crumbs.length,
        separatorBuilder: (_, _) => Center(
          child: GlyphIcon(Glyphs.chevronForward, size: 14, color: scheme.onSurfaceVariant),
        ),
        itemBuilder: (context, index) {
          final (name, path) = crumbs[index];
          final isCurrent = path == current;
          return Center(
            child: PressSurface(
              fill: isCurrent ? scheme.primary.withValues(alpha: 0.14) : const Color(0x00000000),
              shape: AppShape.full,
              onPressed: () => widget.onSelect(path),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: Text(
                  name,
                  maxLines: 1,
                  style: style.copyWith(
                    color: isCurrent ? scheme.primary : scheme.onSurface,
                    fontWeight: isCurrent ? FontWeight.w600 : null,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 上传 / 下载进度
class FilesTransferBar extends StatelessWidget {
  const FilesTransferBar({super.key, required this.transfer, required this.onCancel});

  final FilesTransfer transfer;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final fraction = transfer.fraction;
    final upload = transfer.kind == FilesTransferKind.upload;
    final prefix = transfer.count > 1 ? '${transfer.index}/${transfer.count} · ' : '';
    final sizes = transfer.total > 0
        ? ' · ${Format.bytes(transfer.sent)} / ${Format.bytes(transfer.total)} · ${Format.ratio(fraction ?? 0)}'
        : (transfer.sent > 0 ? ' · ${Format.bytes(transfer.sent)}' : '');
    final detail = '$prefix${upload ? l10n.filesUploading : l10n.filesDownloading}$sizes';
    final margin = context.listInsets.margin;
    return Padding(
      padding: EdgeInsets.fromLTRB(margin, 4, margin, 8),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: context.raisedSurfaceLevel.colorOf(scheme),
          shape: AppShape.lg,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
          child: Row(
            spacing: 10,
            children: [
              GlyphIcon(upload ? AppGlyphs.upload : AppGlyphs.cloudDownload, color: scheme.primary),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Text(
                      transfer.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.subheadline.of(context, emphasized: true),
                    ),
                    LinearProgressIndicator(value: fraction),
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.caption1.of(context).toTabular.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              TextButton(onPressed: onCancel, child: Text(l10n.cancel)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 输入框对话框的一个字段
class FilesPromptField {
  const FilesPromptField({required this.hint, this.value = '', this.keyboardType});

  final String hint;
  final String value;
  final TextInputType? keyboardType;
}

/// 带说明文字、可有多个输入框的对话框；取消返回 null
Future<List<String>?> showFilesPrompt({
  required String title,
  String? message,
  required List<FilesPromptField> fields,
}) =>
    Dialogs.show<List<String>>(child: _FilesPromptDialog(title: title, message: message, fields: fields));

class _FilesPromptDialog extends StatefulWidget {
  const _FilesPromptDialog({required this.title, required this.message, required this.fields});

  final String title;
  final String? message;
  final List<FilesPromptField> fields;

  @override
  State<_FilesPromptDialog> createState() => _FilesPromptDialogState();
}

class _FilesPromptDialogState extends State<_FilesPromptDialog> {
  late final List<TextEditingController> _controllers = [
    for (final field in widget.fields)
      TextEditingController(text: field.value)..selection = TextSelection(baseOffset: 0, extentOffset: field.value.length),
  ];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop<List<String>>([for (final c in _controllers) c.text]);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final message = widget.message;
    return AlertDialog(
      title: widget.title,
      hasFields: true,
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        TextButton(onPressed: _submit, child: Text(l10n.ok)),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (message != null && message.isNotEmpty)
            Text(message, style: AppTextStyle.footnote.of(context).copyWith(color: context.colorScheme.onSurfaceVariant)),
          for (final (index, field) in widget.fields.indexed)
            TextField(
              controller: _controllers[index],
              autofocus: index == 0,
              keyboardType: field.keyboardType ?? TextInputType.url,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              smartDashesType: SmartDashesType.disabled,
              smartQuotesType: SmartQuotesType.disabled,
              textInputAction: index == widget.fields.length - 1 ? TextInputAction.done : TextInputAction.next,
              decoration: InputDecoration(hintText: field.hint),
              onSubmitted: index == widget.fields.length - 1 ? (_) => _submit() : null,
            ),
        ],
      ),
    );
  }
}
