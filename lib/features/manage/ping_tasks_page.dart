import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/komari_client.dart';
import '../../app/navigation.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/node.dart';
import '../../state/instances.dart';
import '../../state/nodes.dart';
import '../../util/json.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/status.dart';
import 'manage_widgets.dart';
import '../../widgets/value_text.dart';

/// 延迟监测任务（对应网页 /admin/ping）：admin:getAllPingTasks 列表、拖拽排序（admin:orderPingTask）、
/// 添加 / 编辑（admin:addPingTask / admin:editPingTask）、删除（admin:deletePingTask）。
class PingTasksPage extends ConsumerStatefulWidget {
  const PingTasksPage({super.key});

  @override
  ConsumerState<PingTasksPage> createState() => _PingTasksPageState();
}

/// admin:getAllPingTasks 返回的 models.PingTask
class PingTaskRecord {
  PingTaskRecord(this.json);

  final Map<String, dynamic> json;

  int get id => asInt(json['id']) ?? 0;
  String get name => asString(json['name']) ?? '';
  List<String> get clients => asList(json['clients']).map((e) => asString(e) ?? '').where((e) => e.isNotEmpty).toList();
  bool get defaultOn => asBool(json['default_on']) ?? false;
  String get type => (asString(json['type']) ?? 'icmp').toLowerCase();
  String get target => asString(json['target']) ?? '';
  int get interval => asInt(json['interval']) ?? 60;
}

class _PingTasksPageState extends ConsumerState<PingTasksPage> {
  List<PingTaskRecord> _tasks = const [];
  bool _loading = true;
  Object? _error;

  KomariClient? get _client => ref.read(clientProvider);

  @override
  void initState() {
    super.initState();
    // 首次加载放到第一帧之后（_load 会同步 setState）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
    });
  }

  Future<void> _load() async {
    final client = _client;
    if (client == null) return;
    setState(() => _loading = true);
    try {
      // 主控按 weight、id 升序返回；没有任务时可能返回 null
      final result = await client.call('admin:getAllPingTasks');
      if (!mounted) return;
      setState(() {
        _tasks = asList(result).map((e) => PingTaskRecord(asMap(e))).toList();
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit([PingTaskRecord? task]) async {
    final saved = await pushPage<bool>(context, PingTaskEditPage(task: task));
    if (saved == true) unawaited(_load());
  }

  Future<void> _delete(PingTaskRecord task) async {
    final l10n = context.l10n;
    final client = _client;
    if (client == null) return;
    final ok = await Dialogs.confirm(
      title: l10n.manageDeleteTask,
      message: l10n.manageDeleteTaskMessage(task.name),
      confirmText: l10n.delete,
      destructive: true,
    );
    if (!ok) return;
    try {
      await client.call('admin:deletePingTask', {
        'id': [task.id],
      });
      if (mounted) setState(() => _tasks = _tasks.where((t) => t.id != task.id).toList());
    } catch (e) {
      Dialogs.error(e);
    }
  }

  /// 与网页一致：{ "id": 序号 }，失败时恢复原顺序
  Future<void> _reorder(int oldIndex, int newIndex) async {
    final client = _client;
    if (client == null) return;
    final previous = _tasks;
    final list = [..._tasks];
    final item = list.removeAt(oldIndex);
    list.insert(newIndex, item);
    setState(() => _tasks = list);
    try {
      await client.call('admin:orderPingTask', {for (final (i, t) in list.indexed) '${t.id}': i});
    } catch (e) {
      if (!mounted) return;
      setState(() => _tasks = previous);
      Dialogs.banner(context.l10n.manageOrderFailed(e.toString()), level: BannerLevel.error);
      unawaited(_load());
    }
  }

  List<PopupMenuItem> _menu(PingTaskRecord task) {
    final l10n = context.l10n;
    return [
      PopupMenuItem(glyph: AppGlyphs.edit, label: l10n.edit, onPressed: () => _edit(task)),
      PopupMenuItem(glyph: AppGlyphs.delete, label: l10n.delete, danger: true, onPressed: () => _delete(task)),
    ];
  }

  Widget _row(int index, List<Node> nodes) {
    final l10n = context.l10n;
    final task = _tasks[index];
    final scheme = context.colorScheme;
    final caption = AppTextStyle.caption1.of(context).copyWith(color: scheme.onSurfaceVariant);
    // 与网页一致：只统计仍存在的节点
    final names = task.clients.map((uuid) => nodes.where((n) => n.uuid == uuid).firstOrNull?.displayName).whereType<String>().toList();
    return SortableItem(
      key: ValueKey(task.id),
      index: index,
      child: ContextMenuRegion(
        menuItems: _menu(task),
        child: ItemPositionProvider(
          position: ItemPosition.get(index, _tasks.length),
          child: DecorationListItem(
            title: Row(spacing: 6, children: [
              Flexible(child: Text(task.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
              ManageBadge(task.type.toUpperCase()),
              if (task.defaultOn) ManageBadge(l10n.manageDefaultOn, color: scheme.success),
            ]),
            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2, children: [
              Text(task.target, maxLines: 1, overflow: TextOverflow.ellipsis, style: caption.copyWith(fontFamily: 'monospace')),
              Text(
                names.isEmpty
                    ? l10n.manageNoServersAssigned
                    : '${l10n.manageServersCount(names.length)} · ${names.join(', ')}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: caption,
              ),
            ]),
            trailing: ValueText(l10n.manageSeconds(task.interval), style: caption),
            onPressed: () => _edit(task),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref.listen(clientProvider, (_, _) => _load());
    final nodes = ref.watch(nodesProvider.select((s) => s.nodes));
    Widget body;
    if (_tasks.isEmpty && _loading) {
      body = const LoadingView();
    } else if (_tasks.isEmpty && _error != null) {
      body = ErrorView(error: _error!, onRetry: _load);
    } else if (_tasks.isEmpty) {
      body = EmptyView(label: l10n.manageNoPingTasks, description: l10n.manageNoPingTasksHint);
    } else {
      body = PrismReorderableListView(
        padding: context.listInsets.page(top: context.contentTopPadding, bottom: 16 + context.bottomInset),
        header: _error == null ? null : InlineNotice(message: _error.toString()),
        footer: _tasks.length < 2 ? null : l10n.manageSortFooter,
        itemCount: _tasks.length,
        itemBuilder: (_, index) => _row(index, nodes),
        proxyDecorator: (_, index, animation) => commonProxyDecorator(_row(index, nodes), index, animation),
        onReorderItem: _reorder,
      );
    }
    return Scaffold(
      title: l10n.managePingTasks,
      isLoading: _loading && _tasks.isNotEmpty,
      canSort: _tasks.length > 1,
      primaryAction: IconButtonData(glyph: AppGlyphs.add, tooltip: l10n.add, onPressed: _edit),
      iconActions: [IconButtonData(glyph: AppGlyphs.refresh, tooltip: l10n.refresh, onPressed: _load)],
      body: body,
    );
  }
}

/// 添加 / 编辑延迟监测任务；表单字段与网页 pingTask.tsx / TaskRow.tsx 相同。保存成功后 pop(true)。
class PingTaskEditPage extends ConsumerStatefulWidget {
  const PingTaskEditPage({super.key, this.task});

  final PingTaskRecord? task;

  @override
  ConsumerState<PingTaskEditPage> createState() => _PingTaskEditPageState();
}

class _PingTaskEditPageState extends ConsumerState<PingTaskEditPage> {
  late final _name = TextEditingController(text: widget.task?.name ?? '');
  late final _target = TextEditingController(text: widget.task?.target ?? '');
  late final _interval = TextEditingController(text: '${widget.task?.interval ?? 60}');
  late String _type = widget.task?.type ?? 'icmp';
  late bool _defaultOn = widget.task?.defaultOn ?? false;
  List<String> _clients = [];
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    if (task != null) {
      // 与网页一致：编辑时去掉已删除的节点
      final known = ref.read(nodesProvider).nodes.map((n) => n.uuid).toSet();
      _clients = known.isEmpty ? task.clients : task.clients.where(known.contains).toList();
    }
    for (final c in [_name, _target, _interval]) {
      c.addListener(_changed);
    }
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    for (final c in [_name, _target, _interval]) {
      c.dispose();
    }
    super.dispose();
  }

  String get _placeholder => switch (_type) {
        'tcp' => '1.1.1.1:80',
        'http' => 'https://1.1.1.1',
        _ => '1.1.1.1',
      };

  bool get _isValid =>
      _name.text.trim().isNotEmpty && _target.text.trim().isNotEmpty && (int.tryParse(_interval.text.trim()) ?? 0) > 0;

  /// 新建：admin:addPingTask { name, type, target, default_on, clients, interval }
  /// 编辑：admin:editPingTask { tasks: [{ id, name, type, target, default_on, clients, interval }] }
  Future<void> _save() async {
    final l10n = context.l10n;
    final client = ref.read(clientProvider);
    if (client == null) return;
    if (!_isValid) {
      setState(() => _error = l10n.manageTaskInvalid);
      return;
    }
    final fields = <String, dynamic>{
      'name': _name.text,
      'type': _type,
      'target': _target.text,
      'default_on': _defaultOn,
      'clients': _clients,
      'interval': int.tryParse(_interval.text.trim()) ?? 60,
    };
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      final task = widget.task;
      if (task != null) {
        fields['id'] = task.id;
        await client.call('admin:editPingTask', {
          'tasks': [fields],
        });
      } else {
        await client.call('admin:addPingTask', fields);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final total = ref.watch(nodesProvider.select((s) => s.nodes.length));
    final editing = widget.task != null;
    return Scaffold(
      title: editing ? l10n.edit : l10n.add,
      confirmationAction: IconButtonData(
        glyph: AppGlyphs.check,
        tooltip: editing ? l10n.save : l10n.add,
        isLoading: _saving,
        onPressed: _saving || !_isValid ? null : _save,
      ),
      body: SectionsView(
        banner: _error == null ? null : InlineNotice(message: _error!),
        children: [
          generateSection(items: [
            FormRow(
              title: l10n.manageTaskName,
              trailing: FormRowTextField(controller: _name, hintText: l10n.manageTaskName),
            ),
            DecorationListItem(
              title: SegmentedControl<String>(
                segments: const [('icmp', 'ICMP'), ('tcp', 'TCP'), ('http', 'HTTP')],
                value: _type,
                onChanged: (v) => setState(() => _type = v),
              ),
            ),
            FormRow(
              title: l10n.manageTaskTarget,
              trailing: FormRowTextField(
                controller: _target,
                hintText: _placeholder,
                keyboardType: TextInputType.url,
                autocorrect: false,
                enableSuggestions: false,
              ),
            ),
            FormRow(
              title: l10n.manageTaskInterval,
              trailing: FormRowTextField(
                controller: _interval,
                hintText: '60',
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
            ),
          ]),
          generateSection(footer: l10n.manageDefaultOnFooter, items: [
            ListItem(
              title: Text(l10n.manageServers),
              trailing: Row(mainAxisSize: MainAxisSize.min, spacing: 4, children: [
                ValueText(l10n.manageSelectedCount(_clients.length, total)),
                const GlyphIcon(AppGlyphs.chevronForward),
              ]),
              onTap: () => pushPage(
                context,
                NodeMultiPickerPage(
                  initial: _clients,
                  onChanged: (selection) => setState(() => _clients = selection),
                ),
              ),
            ),
            ListItem.toggle(
              title: Text(l10n.manageDefaultOn),
              value: _defaultOn,
              onChanged: (v) => setState(() => _defaultOn = v),
            ),
          ]),
        ],
      ),
    );
  }
}

/// 多选节点（对应网页 NodeSelectorDialog）；每次改动都回调 onChanged。
class NodeMultiPickerPage extends ConsumerStatefulWidget {
  const NodeMultiPickerPage({super.key, required this.initial, required this.onChanged});

  final List<String> initial;
  final ValueChanged<List<String>> onChanged;

  @override
  ConsumerState<NodeMultiPickerPage> createState() => _NodeMultiPickerPageState();
}

class _NodeMultiPickerPageState extends ConsumerState<NodeMultiPickerPage> {
  late List<String> _selection = [...widget.initial];
  String _query = '';

  void _set(List<String> next) {
    setState(() => _selection = next);
    widget.onChanged(List.unmodifiable(next));
  }

  List<Node> _filtered(List<Node> nodes) {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return nodes;
    return nodes
        .where((n) => [n.name ?? '', n.region, n.group, n.uuid].any((s) => s.toLowerCase().contains(query)))
        .toList();
  }

  void _toggle(String uuid) =>
      _set(_selection.contains(uuid) ? (_selection.where((u) => u != uuid).toList()) : [..._selection, uuid]);

  void _selectAll(List<Node> visible) =>
      _set([..._selection, for (final n in visible) if (!_selection.contains(n.uuid)) n.uuid]);

  void _invert(List<Node> visible) {
    final current = _selection.toSet();
    final ids = visible.map((n) => n.uuid).toSet();
    _set([
      ..._selection.where((u) => !ids.contains(u)),
      for (final n in visible) if (!current.contains(n.uuid)) n.uuid,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(nodesProvider);
    final visible = _filtered(state.nodes);
    return Scaffold(
      title: l10n.manageSelectServers,
      searchState: AppBarSearchState(onSearch: (q) => setState(() => _query = q)),
      menuItems: [
        PopupMenuItem(glyph: AppGlyphs.selectAll, label: l10n.selectAll, onPressed: () => _selectAll(visible)),
        PopupMenuItem(glyph: AppGlyphs.deselect, label: l10n.manageSelectNone, onPressed: () => _set([])),
        PopupMenuItem(glyph: AppGlyphs.swap, label: l10n.manageSelectInvert, onPressed: () => _invert(visible)),
      ],
      body: visible.isEmpty
          ? EmptyView(label: _query.isEmpty ? l10n.noData : l10n.noSearchResults)
          : SectionsView(children: [
              generateSection(
                title: l10n.manageSelectedCount(_selection.length, state.nodes.length),
                items: [
                  for (final node in visible)
                    ListItem.checkbox(
                      leading: OnlineDot(online: state.isOnline(node.uuid)),
                      title: Text(
                        [if (node.region.isNotEmpty) node.region, node.displayName].join(' '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: node.group.isEmpty ? null : Text(node.group),
                      value: _selection.contains(node.uuid),
                      onChanged: (_) => _toggle(node.uuid),
                    ),
                ],
              ),
            ]),
    );
  }
}
