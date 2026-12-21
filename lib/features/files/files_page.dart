import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart' show SharePlus, ShareParams, XFile;

import '../../api/komari_client.dart';
import '../../app/navigation.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/node.dart';
import '../../state/instances.dart';
import '../../state/providers.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/status.dart';
import 'files_api.dart';
import 'files_controller.dart';
import 'files_editor_page.dart';
import 'files_widgets.dart';

/// 远程文件管理：面包屑导航、目录浏览、搜索、排序、上传下载、新建 / 重命名 / 移动 / 复制 / 删除、
/// 权限与所有者、多选批量操作、小文本文件在线编辑。移植自 FileBrowserView.swift。
class FilesPage extends ConsumerWidget {
  const FilesPage({super.key, required this.node});

  final Node node;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final client = ref.watch(clientProvider);
    if (client == null || !client.isAdmin) {
      final l10n = context.l10n;
      return Scaffold(
        title: node.displayName,
        body: EmptyView(
          label: l10n.permissionDenied,
          description: l10n.filesAdminOnly,
          illustration: NullStatusIllustration.permission,
        ),
      );
    }
    return _FilesBrowser(key: ObjectKey(client), client: client, node: node, prefs: ref.read(prefsProvider));
  }
}

class _FilesBrowser extends StatefulWidget {
  const _FilesBrowser({super.key, required this.client, required this.node, required this.prefs});

  final KomariClient client;
  final Node node;
  final SharedPreferences prefs;

  @override
  State<_FilesBrowser> createState() => _FilesBrowserState();
}

class _FilesBrowserState extends State<_FilesBrowser> {
  static const _sortKeyPref = 'files.sortKey';
  static const _ascendingPref = 'files.ascending';

  late final FilesController _c = FilesController(client: widget.client, uuid: widget.node.uuid);

  @override
  void initState() {
    super.initState();
    final prefs = widget.prefs;
    final savedKey = prefs.getString(_sortKeyPref);
    _c
      ..sortKey = FilesSortKey.values.firstWhere((k) => k.name == savedKey, orElse: () => FilesSortKey.name)
      ..ascending = prefs.getBool(_ascendingPref) ?? true
      ..onError = _showError;
    unawaited(_c.start());
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  AppLocalizations get _l10n => context.l10n;

  void _showError(Object error) {
    if (!mounted) return;
    unawaited(Dialogs.alert(title: _l10n.filesOperationFailed, message: filesErrorText(_l10n, error)));
  }

  // MARK: 动作

  void _open(FilesEntry entry) {
    if (entry.isDirectory) {
      _c.navigate(entry.path);
    } else if (entry.byteSize > FilesApi.maxEditableBytes) {
      unawaited(_offerDownload(entry));
    } else {
      unawaited(
        pushPage(
          context,
          FilesEditorPage(api: _c.api, path: entry.path, name: entry.displayName, knownSize: entry.size),
        ),
      );
    }
  }

  Future<void> _offerDownload(FilesEntry entry) async {
    final ok = await Dialogs.confirm(
      title: _l10n.filesTooLargeTitle,
      message: _l10n.filesTooLargeMessage(entry.displayName),
      confirmText: _l10n.download,
    );
    if (ok) await _download([entry]);
  }

  void _openMatch(FilesSearchMatch match) {
    if (match.isDirectory) {
      _c.navigate(match.path);
    } else {
      final name = FilesPath.basename(match.path);
      unawaited(pushPage(context, FilesEditorPage(api: _c.api, path: match.path, name: name)));
    }
  }

  Future<void> _download(List<FilesEntry> items) async {
    final files = await _c.download(items);
    if (files == null || files.isEmpty || !mounted) return;
    if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      await _saveToDisk(files);
      return;
    }
    final box = context.findRenderObject();
    final origin = box is RenderBox && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
    try {
      await SharePlus.instance.share(
        ShareParams(files: [for (final f in files) XFile(f.path)], sharePositionOrigin: origin),
      );
    } catch (e) {
      _showError(e);
    }
  }

  /// 桌面端没有可用的分享面板（share_plus 在 Linux 上不支持文件）：复制到「下载」文件夹，
  /// 系统没有下载文件夹时让用户选一个文件夹
  Future<void> _saveToDisk(List<File> files) async {
    try {
      var folder = await getDownloadsDirectory();
      if (folder == null || folder.path.isEmpty) {
        final picked = await FilePicker.pickDirectory(dialogTitle: _l10n.filesSaveTo);
        if (picked == null) return;
        folder = Directory(picked.toFilePath());
      }
      final saved = await FilesApi.saveCopies(files, folder);
      if (!mounted) return;
      Dialogs.success(_l10n.filesSavedTo(saved.length == 1 ? saved.first.path : folder.path));
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _pickAndUpload() async {
    final List<PlatformFile> picked;
    try {
      picked = await FilePicker.pickFiles();
    } catch (e) {
      _showError(e);
      return;
    }
    if (picked.isEmpty) return;
    final sources = <FilesUploadSource>[];
    for (final file in picked) {
      final size = file.lengthSync() ?? await file.length() ?? 0;
      sources.add(
        FilesUploadSource(name: file.name, size: size, openRead: file.readAsByteStream, readAll: file.readAsBytes),
      );
    }
    await _c.upload(sources);
  }

  Future<void> _newFolder() async {
    final values = await showFilesPrompt(
      title: _l10n.filesNewFolder,
      message: _l10n.filesNewFolderMessage,
      fields: [FilesPromptField(hint: _l10n.filesFolderName)],
    );
    if (values != null) await _c.createFolder(values.first);
  }

  Future<void> _newFile() async {
    final values = await showFilesPrompt(
      title: _l10n.filesNewFile,
      message: _l10n.filesNewFileMessage,
      fields: [FilesPromptField(hint: _l10n.filesFileName)],
    );
    if (values != null) await _c.createFile(values.first);
  }

  Future<void> _goTo() async {
    final values = await showFilesPrompt(
      title: _l10n.filesGoToPath,
      message: _l10n.filesGoToMessage,
      fields: [FilesPromptField(hint: _l10n.filesPathHint, value: _c.path)],
    );
    if (values != null) await _c.goTo(values.first);
  }

  Future<void> _rename(FilesEntry entry) async {
    final values = await showFilesPrompt(
      title: _l10n.filesRename,
      message: _l10n.filesRenameMessage(entry.displayName),
      fields: [FilesPromptField(hint: _l10n.filesNewName, value: entry.displayName)],
    );
    if (values != null) await _c.rename(entry, values.first);
  }

  String _targetLabel(List<FilesEntry> items) =>
      items.length == 1 ? items.first.displayName : _l10n.filesItemCount(items.length);

  Future<void> _move(List<FilesEntry> items) async {
    if (items.isEmpty) return;
    final values = await showFilesPrompt(
      title: _l10n.filesMoveTitle,
      message: _l10n.filesMoveMessage(_targetLabel(items)),
      fields: [FilesPromptField(hint: _l10n.filesTargetDirectory, value: _c.path)],
    );
    if (values != null) await _c.move(items, values.first);
  }

  Future<void> _copy(List<FilesEntry> items) async {
    if (items.isEmpty) return;
    final values = await showFilesPrompt(
      title: _l10n.filesCopyTitle,
      message: _l10n.filesCopyMessage(_targetLabel(items)),
      fields: [FilesPromptField(hint: _l10n.filesTargetDirectory, value: _c.path)],
    );
    if (values != null) await _c.copy(items, values.first);
  }

  Future<void> _chmod(List<FilesEntry> items) async {
    if (items.isEmpty) return;
    final single = items.length == 1 ? items.first : null;
    final values = await showFilesPrompt(
      title: _l10n.filesChmod,
      message: single == null
          ? _l10n.filesChmodItemsMessage(items.length)
          : _l10n.filesCurrentMode('${single.modeOctal ?? '-'} ${single.mode ?? ''}'.trim()),
      fields: [
        FilesPromptField(hint: _l10n.filesModeHint, value: single?.modeOctal ?? '', keyboardType: TextInputType.number),
      ],
    );
    if (values != null) await _c.chmod(items, values.first);
  }

  Future<void> _chown(List<FilesEntry> items) async {
    final targets = items.where((e) => e.supportsOwnership).toList();
    if (targets.isEmpty) return;
    final single = targets.length == 1 ? targets.first : null;
    final values = await showFilesPrompt(
      title: _l10n.filesChown,
      message: _l10n.filesChownMessage(_targetLabel(targets)),
      fields: [
        FilesPromptField(hint: _l10n.filesUser, value: single?.owner ?? ''),
        FilesPromptField(hint: _l10n.filesGroup, value: single?.group ?? ''),
      ],
    );
    if (values != null) await _c.chown(targets, values[0], values[1]);
  }

  Future<void> _delete(List<FilesEntry> items) async {
    if (items.isEmpty) return;
    final single = items.length == 1 ? items.first : null;
    final ok = await Dialogs.confirm(
      title: _l10n.confirmDelete,
      message: single == null
          ? _l10n.filesDeleteItemsMessage(items.length)
          : single.isDirectory
          ? _l10n.filesDeleteFolderMessage(single.displayName)
          : _l10n.filesDeleteFileMessage(single.displayName),
      confirmText: _l10n.delete,
      destructive: true,
    );
    if (ok) await _c.delete(items);
  }

  void _setSort(FilesSortKey key) {
    _c.setSort(key);
    unawaited(widget.prefs.setString(_sortKeyPref, key.name));
  }

  void _setAscending(bool value) {
    _c.setAscending(value);
    unawaited(widget.prefs.setBool(_ascendingPref, value));
  }

  // MARK: 菜单

  List<PopupMenuItem> _entryMenu(FilesEntry entry) {
    final l10n = _l10n;
    return [
      if (entry.isDirectory)
        PopupMenuItem(glyph: AppGlyphs.chevronForward, label: l10n.filesOpen, onPressed: () => _c.navigate(entry.path))
      else ...[
        PopupMenuItem(glyph: AppGlyphs.profiles, label: l10n.filesViewEdit, onPressed: () => _open(entry)),
        PopupMenuItem(
          glyph: AppGlyphs.cloudDownload,
          label: l10n.download,
          onPressed: _c.transferring ? null : () => _download([entry]),
        ),
      ],
      PopupMenuItem(glyph: AppGlyphs.checkCircle, label: l10n.select, onPressed: () => _c.startSelecting(entry.path)),
      PopupMenuItem(
        glyph: AppGlyphs.edit,
        label: l10n.filesRename,
        section: const PopupMenuSection(),
        onPressed: () => _rename(entry),
      ),
      PopupMenuItem(glyph: AppGlyphs.swap, label: l10n.filesMoveTo, onPressed: () => _move([entry])),
      PopupMenuItem(glyph: AppGlyphs.copy, label: l10n.filesCopyTo, onPressed: () => _copy([entry])),
      PopupMenuItem(glyph: AppGlyphs.lock, label: l10n.filesChmod, onPressed: () => _chmod([entry])),
      if (entry.supportsOwnership)
        PopupMenuItem(glyph: AppGlyphs.account, label: l10n.filesChown, onPressed: () => _chown([entry])),
      PopupMenuItem(glyph: AppGlyphs.link, label: l10n.filesCopyPath, onPressed: () => Dialogs.copy(entry.path)),
      PopupMenuItem(
        glyph: AppGlyphs.delete,
        label: l10n.delete,
        danger: true,
        section: const PopupMenuSection(),
        onPressed: () => _delete([entry]),
      ),
    ];
  }

  List<PopupMenuItem> _matchMenu(FilesSearchMatch match) => [
    PopupMenuItem(
      glyph: AppGlyphs.chevronForward,
      label: _l10n.filesOpenEnclosing,
      onPressed: () => _c.navigate(FilesPath.dirname(match.path)),
    ),
    PopupMenuItem(glyph: AppGlyphs.link, label: _l10n.filesCopyPath, onPressed: () => Dialogs.copy(match.path)),
  ];

  List<PopupMenuItem> _addMenu() => [
    PopupMenuItem(glyph: AppGlyphs.add, label: _l10n.filesNewFolder, onPressed: _newFolder),
    PopupMenuItem(glyph: AppGlyphs.compose, label: _l10n.filesNewFile, onPressed: _newFile),
    PopupMenuItem(
      glyph: AppGlyphs.upload,
      label: _l10n.filesUploadFile,
      onPressed: _c.transferring ? null : _pickAndUpload,
    ),
  ];

  List<PopupMenuItem> _overflowMenu() {
    final l10n = _l10n;
    String sortLabel(FilesSortKey key) => switch (key) {
      FilesSortKey.name => l10n.filesSortName,
      FilesSortKey.size => l10n.filesSortSize,
      FilesSortKey.modified => l10n.filesSortModified,
    };
    return [
      PopupMenuItem(
        glyph: AppGlyphs.sort,
        label: l10n.sort,
        detail: sortLabel(_c.sortKey),
        subItems: [
          for (final key in FilesSortKey.values)
            PopupMenuItem(label: sortLabel(key), checked: _c.sortKey == key, onPressed: () => _setSort(key)),
          PopupMenuItem(
            label: l10n.filesSortAscending,
            checked: _c.ascending,
            section: const PopupMenuSection(),
            onPressed: () => _setAscending(true),
          ),
          PopupMenuItem(label: l10n.filesSortDescending, checked: !_c.ascending, onPressed: () => _setAscending(false)),
        ],
      ),
      PopupMenuItem(
        glyph: AppGlyphs.checkCircle,
        label: l10n.select,
        onPressed: _c.entries.isEmpty ? null : () => _c.startSelecting(),
      ),
      PopupMenuItem(
        glyph: AppGlyphs.target,
        label: l10n.filesGoToPath,
        section: const PopupMenuSection(),
        onPressed: _goTo,
      ),
      PopupMenuItem(glyph: AppGlyphs.link, label: l10n.filesCopyCurrentPath, onPressed: () => Dialogs.copy(_c.path)),
      PopupMenuItem(glyph: AppGlyphs.refresh, label: l10n.refresh, onPressed: _c.reload),
    ];
  }

  List<PopupMenuItem> _selectionMenu(List<FilesEntry> items) {
    final l10n = _l10n;
    final hasFiles = items.any((e) => !e.isDirectory);
    return [
      PopupMenuItem(
        glyph: AppGlyphs.cloudDownload,
        label: l10n.download,
        onPressed: hasFiles && !_c.transferring ? () => _download(items) : null,
      ),
      PopupMenuItem(glyph: AppGlyphs.swap, label: l10n.filesMoveTo, onPressed: () => _move(items)),
      PopupMenuItem(glyph: AppGlyphs.copy, label: l10n.filesCopyTo, onPressed: () => _copy(items)),
      PopupMenuItem(glyph: AppGlyphs.lock, label: l10n.filesChmod, onPressed: () => _chmod(items)),
      if (items.any((e) => e.supportsOwnership))
        PopupMenuItem(glyph: AppGlyphs.account, label: l10n.filesChown, onPressed: () => _chown(items)),
    ];
  }

  // MARK: 界面

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: _c, builder: (context, _) => _buildScaffold(context));

  Widget _buildScaffold(BuildContext context) {
    final l10n = context.l10n;
    final selecting = _c.selecting;
    final selectedItems = _c.selectedEntries;
    final ready = _c.path.isNotEmpty;
    return PopGuard(
      onPop: selecting
          ? (_) {
              _c.stopSelecting();
              return false;
            }
          : null,
      child: Scaffold(
        key: ValueKey(_c.searchEpoch),
        title: selecting ? l10n.filesSelectedCount(selectedItems.length) : widget.node.displayName,
        isLoading: _c.loading || _c.busy || _c.searching,
        searchState: AppBarSearchState(onSearch: _c.setQuery),
        header: _buildHeader(context),
        primaryAction: selecting || !ready
            ? null
            : IconButtonData(glyph: AppGlyphs.add, tooltip: l10n.add, onPressed: null, menuItems: _addMenu),
        iconActions: [
          if (!selecting)
            IconButtonData(
              glyph: AppGlyphs.arrowUp,
              tooltip: l10n.filesParentDirectory,
              onPressed: _c.atRoot ? null : _c.goUp,
            ),
        ],
        menuItems: selecting || !ready ? const [] : _overflowMenu(),
        selectionActions: selecting
            ? [
                IconButtonData(
                  glyph: AppGlyphs.delete,
                  tooltip: l10n.delete,
                  onPressed: selectedItems.isEmpty ? null : () => _delete(selectedItems),
                ),
                IconButtonData(
                  glyph: AppGlyphs.more,
                  tooltip: l10n.more,
                  onPressed: null,
                  menuItems: selectedItems.isEmpty ? null : () => _selectionMenu(selectedItems),
                ),
                IconButtonData(glyph: AppGlyphs.selectAll, tooltip: l10n.selectAll, onPressed: _c.selectAll),
                IconButtonData(glyph: AppGlyphs.close, tooltip: l10n.close, onPressed: _c.stopSelecting),
              ]
            : const [],
        body: _buildBody(context),
      ),
    );
  }

  Widget? _buildHeader(BuildContext context) {
    final transfer = _c.transfer;
    if (_c.path.isEmpty && transfer == null) return null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_c.path.isNotEmpty) FilesBreadcrumbBar(path: _c.path, onSelect: _c.navigate),
        if (transfer != null) FilesTransferBar(transfer: transfer, onCancel: _c.cancelTransfer),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    final l10n = context.l10n;
    final loadError = _c.loadError;
    if (loadError != null && _c.entries.isEmpty) {
      return ErrorView(error: filesErrorText(l10n, loadError), onRetry: _c.reload);
    }
    if (_c.path.isEmpty || (_c.loading && _c.entries.isEmpty)) return const LoadingView();
    final hasQuery = _c.query.trim().isNotEmpty;
    final visible = _c.visibleEntries;
    if (!hasQuery && visible.isEmpty && loadError == null) {
      return EmptyView(label: l10n.filesEmptyDirectory, illustration: NullStatusIllustration.data);
    }
    final folders = _c.entries.where((e) => e.isDirectory).length;
    return CustomScrollView(
      slivers: [
        SliverSections(
          bottom: 16,
          slivers: [
            if (loadError != null)
              SliverToBoxAdapter(
                child: generateSection(
                  items: [
                    ListItem(
                      leading: GlyphIcon(AppGlyphs.warning, color: context.colorScheme.error),
                      title: Text(filesErrorText(l10n, loadError)),
                      onTap: _c.reload,
                    ),
                  ],
                ),
              ),
            if (hasQuery)
              ..._buildSearchSlivers(context, visible)
            else
              generateSliverSection(
                items: visible,
                itemBuilder: _buildEntryRow,
                footer: l10n.filesFolderCount(folders, _c.entries.length - folders),
                last: true,
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildEntryRow(FilesEntry entry) => FilesEntryRow(
    key: ValueKey(entry.path),
    entry: entry,
    selecting: _c.selecting,
    selected: _c.selected.contains(entry.path),
    onTap: () => _open(entry),
    onToggle: () => _c.toggleSelected(entry.path),
    menuBuilder: (_) => _entryMenu(entry),
  );

  List<Widget> _buildSearchSlivers(BuildContext context, List<FilesEntry> visible) {
    final l10n = context.l10n;
    final query = _c.query.trim();
    final results = _c.searchResults;
    return [
      SliverToBoxAdapter(
        child: generateSection(
          items: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: SegmentedControl<bool>(
                segments: [(false, l10n.filesSearchName), (true, l10n.filesSearchContent)],
                value: _c.searchContent,
                onChanged: _c.setSearchContent,
              ),
            ),
            if (_c.searching)
              ListItem(leading: const ActivityIndicator(size: 18), title: Text(l10n.filesSearching))
            else if (results == null)
              ListItem(
                leading: const GlyphIcon(AppGlyphs.search),
                title: Text(l10n.filesSearchSubdirectories(query)),
                onTap: _c.runSearch,
              ),
          ],
        ),
      ),
      if (results != null && results.isEmpty)
        SliverToBoxAdapter(
          child: generateSection(items: [ListItem(title: Text(l10n.filesNoMatches))]),
        ),
      if (results != null)
        generateSliverSection(
          title: _c.searchLimited ? l10n.filesSearchLimited(results.length) : l10n.filesSearchFound(results.length),
          items: results,
          itemBuilder: (match) => FilesSearchRow(
            key: ValueKey(match.id),
            match: match,
            root: _c.path,
            onTap: () => _openMatch(match),
            menuBuilder: (_) => _matchMenu(match),
          ),
          last: true,
        )
      else if (!_c.searchContent)
        generateSliverSection(
          title: l10n.filesInThisDirectory,
          items: visible,
          itemBuilder: _buildEntryRow,
          last: true,
        ),
    ];
  }
}
