import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/komari_client.dart';
import '../../app/navigation.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/node.dart';
import '../../state/instances.dart';
import '../../state/nodes.dart';
import '../../state/providers.dart';
import '../../util/format.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/status.dart';
import 'exec_controller.dart';
import 'exec_tasks_page.dart';

/// 等宽字体：iOS 用 Menlo，Android 回退到系统 monospace
TextStyle _mono(TextStyle base) =>
    base.copyWith(fontFamily: 'Menlo', fontFamilyFallback: const ['monospace', 'Courier']);

/// 批量执行命令：多选节点（分组 / 在线筛选、全选）、输入命令、admin:exec 下发（需要时输入两步验证码）、
/// 轮询每台节点的输出与退出码、历史命令。移植自 ExecView.swift。
class ExecPage extends ConsumerWidget {
  const ExecPage({super.key, this.nodes = const [], this.command = ''});

  /// Opened from a node: those nodes start selected, with this command.
  final List<String> nodes;
  final String command;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final client = ref.watch(clientProvider);
    if (client == null || !client.isAdmin) {
      final l10n = context.l10n;
      return Scaffold(
        title: l10n.execTitle,
        body: EmptyView(
          label: l10n.permissionDenied,
          description: l10n.execAdminOnly,
          illustration: NullStatusIllustration.permission,
        ),
      );
    }
    return _ExecView(key: ObjectKey(client), client: client, nodes: nodes, command: command);
  }
}

class _ExecView extends ConsumerStatefulWidget {
  const _ExecView({super.key, required this.client, required this.nodes, required this.command});

  final KomariClient client;
  final List<String> nodes;
  final String command;

  @override
  ConsumerState<_ExecView> createState() => _ExecViewState();
}

class _ExecViewState extends ConsumerState<_ExecView> {
  static const _historyPref = 'exec.history';
  static const _timeoutPref = 'exec.timeout';
  static const _historyLimit = 20;

  /// 超长输出只显示前一部分，复制按钮仍复制完整内容
  static const _displayLimit = 100000;

  late final ExecController _c = ExecController(widget.client);
  final _command = TextEditingController();
  late final SharedPreferences _prefs = ref.read(prefsProvider);

  String _query = '';
  String _group = '';
  bool _onlineOnly = false;
  List<String> _history = const [];

  @override
  void initState() {
    super.initState();
    _c.onError = _showError;
    final timeout = _prefs.getInt(_timeoutPref);
    if (timeout != null && ExecController.timeoutOptions.contains(timeout)) _c.timeout = timeout;
    _history = _loadHistory();
    _c.selected.addAll(widget.nodes);
    _command.text = widget.command;
  }

  /// The panel's record of commands, which also has those from the web.
  Future<void> _openServerHistory() async {
    final reuse = await pushPage<ExecTaskReuse>(context, ExecTasksPage(client: widget.client));
    if (reuse == null || !mounted) return;
    final known = ref.read(nodesProvider).nodes.map((n) => n.uuid).toSet();
    setState(() {
      _c.selected
        ..clear()
        ..addAll(reuse.clients.where(known.contains));
      _command.text = reuse.command;
      _command.selection = TextSelection.collapsed(offset: reuse.command.length);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    _command.dispose();
    super.dispose();
  }

  AppLocalizations get _l10n => context.l10n;

  void _showError(Object error) {
    if (!mounted) return;
    final message = error is ExecMissingTaskId ? _l10n.execMissingTaskId : error.toString();
    unawaited(Dialogs.alert(title: _l10n.execFailed, message: message));
  }

  // MARK: 历史

  List<String> _loadHistory() {
    try {
      final list = jsonDecode(_prefs.getString(_historyPref) ?? '[]');
      if (list is List) return list.whereType<String>().toList();
    } catch (_) {}
    return const [];
  }

  void _saveHistory(List<String> list) {
    setState(() => _history = list);
    unawaited(_prefs.setString(_historyPref, jsonEncode(list)));
  }

  void _remember(String command) {
    final list = [command, ..._history.where((c) => c != command)];
    _saveHistory(list.length > _historyLimit ? list.sublist(0, _historyLimit) : list);
  }

  static String _historyTitle(String command) {
    final lines = command.split('\n').where((l) => l.trim().isNotEmpty).toList();
    final first = (lines.isEmpty ? command : lines.first).trim();
    final title = first.length > 60 ? '${first.substring(0, 60)}…' : first;
    return lines.length > 1 ? '$title ⏎' : title;
  }

  List<PopupMenuItem> _historyMenu() {
    final server = PopupMenuItem(
      glyph: AppGlyphs.logs,
      label: _l10n.execTasksTitle,
      section: const PopupMenuSection(),
      onPressed: () => unawaited(_openServerHistory()),
    );
    if (_history.isEmpty) return [PopupMenuItem(label: _l10n.execNoHistory), server];
    return [
      for (final item in _history)
        PopupMenuItem(
          label: _historyTitle(item),
          onPressed: () {
            _command.text = item;
            _command.selection = TextSelection.collapsed(offset: item.length);
          },
        ),
      PopupMenuItem(
        glyph: AppGlyphs.delete,
        label: _l10n.execClearHistory,
        danger: true,
        section: const PopupMenuSection(),
        onPressed: () => _saveHistory(const []),
      ),
      server,
    ];
  }

  // MARK: 节点

  bool _matches(Node node, String query) {
    if (query.isEmpty) return true;
    return node.displayName.toLowerCase().contains(query) ||
        node.region.toLowerCase().contains(query) ||
        node.group.toLowerCase().contains(query) ||
        node.tagList.any((t) => t.toLowerCase().contains(query)) ||
        node.uuid.toLowerCase().startsWith(query);
  }

  /// 搜索、分组、在线筛选后的节点，在线的在前
  List<Node> _filteredNodes(NodesState state, String group) {
    final query = _query.trim().toLowerCase();
    final matched = state.nodes.where((n) {
      if (group.isNotEmpty && n.group != group) return false;
      if (_onlineOnly && !state.isOnline(n.uuid) && !_c.selected.contains(n.uuid)) return false;
      return _matches(n, query);
    }).toList();
    return [...matched.where((n) => state.isOnline(n.uuid)), ...matched.where((n) => !state.isOnline(n.uuid))];
  }

  /// 按节点列表顺序排列已选节点
  List<String> _orderedSelection(NodesState state) {
    final known = state.nodes.map((n) => n.uuid).where(_c.selected.contains).toList();
    final extra = _c.selected.where((u) => !known.contains(u)).toList()..sort();
    return [...known, ...extra];
  }

  String _displayName(NodesState state, String uuid) =>
      state.node(uuid)?.displayName ?? (uuid.length > 8 ? uuid.substring(0, 8) : uuid);

  // MARK: 执行

  bool get _canRun => !_c.running && _c.selected.isNotEmpty && _command.text.trim().isNotEmpty;

  Future<void> _run({String? code}) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final command = _command.text;
    final clients = _orderedSelection(ref.read(nodesProvider));
    final (outcome, error) = await _c.run(command, clients, twoFactorCode: code);
    if (!mounted) return;
    switch (outcome) {
      case ExecRunOutcome.started:
        _remember(command);
        if (error != null) _showError(error);
      case ExecRunOutcome.twoFactorRequired:
      case ExecRunOutcome.twoFactorInvalid:
        final next = await Dialogs.input(
          title: outcome == ExecRunOutcome.twoFactorInvalid ? _l10n.execTwoFactorInvalid : _l10n.execTwoFactorTitle,
          hint: _l10n.execTwoFactorHint,
          keyboardType: TextInputType.number,
        );
        final trimmed = next?.trim() ?? '';
        if (trimmed.isNotEmpty && mounted) await _run(code: trimmed);
      case ExecRunOutcome.failed:
        if (error != null) _showError(error);
    }
  }

  void _setTimeout(int seconds) {
    _c.setTimeout(seconds);
    unawaited(_prefs.setInt(_timeoutPref, seconds));
  }

  String _timeoutLabel(int seconds) => seconds < 60 ? _l10n.execSeconds(seconds) : _l10n.execMinutes(seconds ~/ 60);

  // MARK: 界面

  @override
  Widget build(BuildContext context) {
    final nodes = ref.watch(nodesProvider);
    return ListenableBuilder(
      listenable: Listenable.merge([_c, _command]),
      builder: (context, _) => _buildScaffold(context, nodes),
    );
  }

  Widget _buildScaffold(BuildContext context, NodesState nodes) {
    final l10n = context.l10n;
    final busy = _c.running || _c.polling;
    return Scaffold(
      title: l10n.execTitle,
      isLoading: busy,
      searchState: AppBarSearchState(onSearch: (q) => setState(() => _query = q)),
      primaryAction: _c.polling
          ? IconButtonData(glyph: AppGlyphs.block, tooltip: l10n.execStopWaiting, onPressed: _c.stopPolling)
          : IconButtonData(
              glyph: AppGlyphs.send,
              tooltip: l10n.execRun,
              isLoading: _c.running,
              onPressed: _canRun ? _run : null,
            ),
      iconActions: [
        IconButtonData(glyph: AppGlyphs.clock, tooltip: l10n.execHistory, onPressed: null, menuItems: _historyMenu),
      ],
      body: SectionsView(
        children: [
          ..._buildCommandSections(context),
          if (_c.targets.isNotEmpty) _buildResultsSection(context, nodes),
          ..._buildNodeSections(context, nodes),
        ],
      ),
    );
  }

  List<Widget> _buildCommandSections(BuildContext context) {
    final l10n = context.l10n;
    return [
      generateSection(
        title: l10n.execCommand,
        items: [
          FilledInputTheme(
            borderRadius: AppRadius.xl,
            contentPadding: const EdgeInsets.all(14),
            child: TextField(
              controller: _command,
              minLines: 4,
              maxLines: 10,
              keyboardType: TextInputType.multiline,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              smartDashesType: SmartDashesType.disabled,
              smartQuotesType: SmartQuotesType.disabled,
              style: _mono(AppTextStyle.callout.of(context)),
              decoration: InputDecoration(hintText: l10n.execCommandHint),
            ),
          ),
        ],
      ),
      generateSection(
        footer: l10n.execFooter,
        items: [
          ListItem<int>.options(
            title: Text(l10n.execTimeout),
            options: ExecController.timeoutOptions,
            value: _c.timeout,
            textBuilder: _timeoutLabel,
            onChanged: _setTimeout,
          ),
        ],
      ),
      Padding(
        // Clear of the section footer above it.
        padding: const EdgeInsets.only(top: 24, bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: _c.polling
                  ? OutlinedButton.icon(
                      onPressed: _c.stopPolling,
                      icon: const GlyphIcon(AppGlyphs.block),
                      label: Text(l10n.execStopWaiting),
                    )
                  : FilledButton.icon(
                      onPressed: _canRun ? _run : null,
                      icon: _c.running
                          ? ActivityIndicator(size: 18, color: context.colorScheme.onPrimary)
                          : const GlyphIcon(AppGlyphs.send),
                      label: Text(_c.running ? l10n.execRunning : l10n.execRun),
                    ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _buildResultsSection(BuildContext context, NodesState nodes) {
    final l10n = context.l10n;
    final taskId = _c.taskId;
    return generateSection(
      title: l10n.execResultsTitle(_c.finishedCount, _c.targets.length),
      footer: taskId == null ? null : l10n.execTaskId(taskId),
      items: [
        for (final uuid in _c.targets) ...[
          _buildResultHeader(context, uuid, _displayName(nodes, uuid)),
          if (_c.expanded.contains(uuid)) _buildResultOutput(context, uuid),
        ],
      ],
    );
  }

  Widget _buildResultHeader(BuildContext context, String uuid, String name) {
    final scheme = context.colorScheme;
    final result = _c.results[uuid];
    final phase = _c.phaseOf(uuid);
    final code = result?.exitCode;
    final Widget icon = switch (phase) {
      ExecResultPhase.running => const ActivityIndicator(size: 18),
      ExecResultPhase.timedOut => GlyphIcon(AppGlyphs.clock, color: scheme.warning),
      ExecResultPhase.stopped => GlyphIcon(AppGlyphs.block, color: scheme.onSurfaceVariant),
      ExecResultPhase.finished =>
        code == 0
            ? GlyphIcon(AppGlyphs.checkCircle, color: scheme.success)
            : GlyphIcon(AppGlyphs.error, color: scheme.error),
    };
    final Widget badge = switch (phase) {
      ExecResultPhase.running => Text(
        _l10n.execStatusRunning,
        style: AppTextStyle.caption1.of(context).copyWith(color: scheme.onSurfaceVariant),
      ),
      ExecResultPhase.timedOut => _Badge(text: _l10n.execStatusTimedOut, color: scheme.warning),
      ExecResultPhase.stopped => _Badge(text: _l10n.execStatusStopped, color: scheme.onSurfaceVariant),
      ExecResultPhase.finished =>
        code == null
            ? _Badge(text: _l10n.execStatusFailed, color: scheme.error)
            : _Badge(text: _l10n.execExitCode(code), color: code == 0 ? scheme.success : scheme.error),
    };
    final expanded = _c.expanded.contains(uuid);
    return DecorationListItem(
      leading: icon,
      useItemIcon: true,
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          badge,
          GlyphIcon(expanded ? AppGlyphs.chevronUp : AppGlyphs.chevronDown, size: 18, color: scheme.onSurfaceVariant),
        ],
      ),
      onPressed: () => _c.toggleExpanded(uuid),
    );
  }

  Widget _buildResultOutput(BuildContext context, String uuid) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final result = _c.results[uuid];
    final output = result?.output ?? '';
    final finished = result?.finishedAt;
    final secondary = AppTextStyle.caption1.of(context).copyWith(color: scheme.onSurfaceVariant);
    final placeholder = switch (_c.phaseOf(uuid)) {
      ExecResultPhase.running => l10n.execWaitingOutput,
      ExecResultPhase.timedOut => l10n.execTimedOutNoResult,
      ExecResultPhase.stopped => l10n.execStoppedWaiting,
      ExecResultPhase.finished => l10n.execNoOutput,
    };
    final displayed = output.length > _displayLimit
        ? '${output.substring(0, _displayLimit)}\n${l10n.execOutputTruncated}'
        : output;
    return DecorationListItem(
      alignment: ListRowAlignment.top,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          if (output.isEmpty)
            Text(placeholder, style: secondary)
          else
            DecoratedBox(
              decoration: ShapeDecoration(color: scheme.surfaceContainerHighest, shape: AppShape.md),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(10),
                // A field can't size itself to unbounded width, so the
                // output is plain text made selectable.
                child: SelectionArea(
                  child: Text(
                    displayed,
                    softWrap: false,
                    style: _mono(AppTextStyle.caption1.of(context)).copyWith(color: scheme.onSurface),
                  ),
                ),
              ),
            ),
          if (finished != null || output.isNotEmpty)
            Row(
              children: [
                if (finished != null) Text(Format.dateTime(finished), style: secondary),
                const Spacer(),
                if (output.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => Dialogs.copy(output),
                    icon: const GlyphIcon(AppGlyphs.copy, size: 16),
                    label: Text(l10n.execCopyOutput),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  List<Widget> _buildNodeSections(BuildContext context, NodesState nodes) {
    final l10n = context.l10n;
    final groups = nodes.groups;
    final group = groups.contains(_group) ? _group : '';
    final filtered = _filteredNodes(nodes, group);
    final onlineVisible = filtered.where((n) => nodes.isOnline(n.uuid)).map((n) => n.uuid).toList();
    return [
      generateSection(
        title: l10n.execTargetNodes(_c.selected.length),
        actions: [
          IconButtonData(
            glyph: AppGlyphs.selectAll,
            tooltip: l10n.execSelectOnline,
            onPressed: onlineVisible.isEmpty ? null : () => _c.selectAll(onlineVisible),
          ),
          IconButtonData(
            glyph: AppGlyphs.deselect,
            tooltip: l10n.execDeselectAll,
            onPressed: _c.selected.isEmpty ? null : _c.deselectAll,
          ),
        ],
        items: [
          if (groups.isNotEmpty)
            ListItem<String>.options(
              title: Text(l10n.execGroup),
              options: ['', ...groups],
              value: group,
              textBuilder: (g) => g.isEmpty ? l10n.execAllGroups : g,
              onChanged: (g) => setState(() => _group = g),
            ),
          ListItem.toggle(
            title: Text(l10n.execOnlineOnly),
            value: _onlineOnly,
            onChanged: (v) => setState(() => _onlineOnly = v),
          ),
        ],
      ),
      if (nodes.loading && nodes.nodes.isEmpty)
        generateSection(
          items: [ListItem(leading: const ActivityIndicator(size: 18), title: Text(l10n.loading))],
        )
      else if (nodes.nodes.isEmpty)
        generateSection(items: [ListItem(title: Text(nodes.error ?? l10n.execNoNodes))])
      else if (filtered.isEmpty)
        generateSection(items: [ListItem(title: Text(l10n.execNoMatchingNodes))])
      else
        generateSection(items: [for (final node in filtered) _buildNodeRow(context, nodes, node)]),
    ];
  }

  Widget _buildNodeRow(BuildContext context, NodesState nodes, Node node) {
    final l10n = context.l10n;
    final online = nodes.isOnline(node.uuid);
    final selected = _c.selected.contains(node.uuid);
    final region = node.region;
    final subtitle = [if (!online) l10n.offline, if (node.group.isNotEmpty) node.group].join(' · ');
    return ListItem.checkbox(
      key: ValueKey(node.uuid),
      leading: _OnlineDot(online: online),
      title: Text(
        region.isEmpty ? node.displayName : '$region ${node.displayName}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: subtitle.isEmpty ? null : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      value: selected,
      onChanged: !online && !selected ? null : (_) => _c.toggle(node.uuid),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(color: color.withValues(alpha: 0.15), shape: AppShape.full),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Text(text, style: AppTextStyle.caption1.of(context, emphasized: true).toTabular.copyWith(color: color)),
    ),
  );
}

class _OnlineDot extends StatelessWidget {
  const _OnlineDot({required this.online});

  final bool online;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return SizedBox.square(
      dimension: 24,
      child: Center(
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: online ? scheme.success : scheme.onSurfaceVariant.withValues(alpha: 0.4),
            shape: const CircleBorder(),
          ),
          child: const SizedBox.square(dimension: 9),
        ),
      ),
    );
  }
}
