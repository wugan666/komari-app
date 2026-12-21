import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/komari_client.dart';
import '../../app/navigation.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../state/nodes.dart';
import '../../util/dates.dart';
import '../../util/format.dart';
import '../../util/json.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/status.dart';
import '../manage/manage_widgets.dart';
import 'exec_controller.dart';

/// A command the panel ran (admin:getTasks), from this app, the web or the API.
class ExecTask {
  ExecTask(Map<String, dynamic> json)
    : id = asString(json['task_id']) ?? '',
      command = asString(json['command']) ?? '',
      clients = [for (final c in asList(json['clients'])) ?asString(c)],
      results = [for (final r in asList(json['results'])) ExecTaskResult(Map<String, dynamic>.of(asMap(r)))];

  final String id;
  final String command;
  final List<String> clients;
  final List<ExecTaskResult> results;

  /// The task itself has no time: its earliest result's.
  DateTime? get startedAt {
    DateTime? first;
    for (final r in results) {
      final at = parseKomariDate(r.json['created_at']);
      if (at != null && (first == null || at.isBefore(first))) first = at;
    }
    return first;
  }

  int get succeeded => results.where((r) => r.isFinished && r.exitCode == 0).length;
  int get failed => results.where((r) => r.isFinished && r.exitCode != 0).length;
}

/// A command's first line, marked when more follow.
String _title(String command) {
  final lines = command.split('\n').where((l) => l.trim().isNotEmpty).toList();
  final first = (lines.isEmpty ? command : lines.first).trim();
  return lines.length > 1 ? '$first ⏎' : first;
}

/// What to run again: the exec page takes it as its command and nodes.
typedef ExecTaskReuse = ({String command, List<String> clients});

/// The panel's record of commands run, newest first.
class ExecTasksPage extends ConsumerStatefulWidget {
  const ExecTasksPage({super.key, required this.client});

  final KomariClient client;

  @override
  ConsumerState<ExecTasksPage> createState() => _ExecTasksPageState();
}

class _ExecTasksPageState extends ConsumerState<ExecTasksPage> {
  /// The record holds every result in full: keep what shows bounded.
  static const _limit = 200;

  List<ExecTask> _tasks = const [];
  bool _loading = true;
  Object? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = [for (final t in asList(await widget.client.call('admin:getTasks'))) ExecTask(asMap(t))];
      final far = DateTime.fromMillisecondsSinceEpoch(0);
      list.sort((a, b) => (b.startedAt ?? far).compareTo(a.startedAt ?? far));
      if (!mounted) return;
      setState(() {
        _tasks = list.take(_limit).toList();
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(ExecTask task) async {
    final reuse = await pushPage<ExecTaskReuse>(context, _ExecTaskDetailPage(task: task));
    if (reuse != null && mounted) Navigator.of(context).pop(reuse);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final query = _query.trim().toLowerCase();
    final tasks = query.isEmpty ? _tasks : _tasks.where((t) => t.command.toLowerCase().contains(query)).toList();
    final Widget body;
    if (_tasks.isEmpty && _loading) {
      body = const LoadingView();
    } else if (_tasks.isEmpty && _error != null) {
      body = ErrorView(error: _error!, onRetry: _load);
    } else if (tasks.isEmpty) {
      body = EmptyView(label: query.isEmpty ? l10n.execTasksEmpty : l10n.noSearchResults);
    } else {
      body = SectionsView(
        banner: _error == null ? null : InlineNotice(message: _error.toString()),
        children: [
          generateSection(
            footer: _tasks.length >= _limit ? l10n.execTasksLimit(_limit) : null,
            items: [
              for (final task in tasks)
                ListItem(
                  title: Text(_title(task.command), maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    [
                      Format.dateTime(task.startedAt),
                      l10n.execTasksSummary(task.clients.length, task.succeeded, task.failed),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  trailing: const GlyphIcon(AppGlyphs.chevronForward),
                  onTap: () => _open(task),
                ),
            ],
          ),
        ],
      );
    }
    return Scaffold(
      title: l10n.execTasksTitle,
      isLoading: _loading && _tasks.isNotEmpty,
      searchState: AppBarSearchState(onSearch: (q) => setState(() => _query = q)),
      iconActions: [IconButtonData(glyph: AppGlyphs.refresh, tooltip: l10n.refresh, onPressed: _load)],
      body: body,
    );
  }
}

class _ExecTaskDetailPage extends ConsumerWidget {
  const _ExecTaskDetailPage({required this.task});

  final ExecTask task;

  /// Long outputs show their start; copy takes all of it.
  static const _displayLimit = 20000;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final nodes = ref.watch(nodesProvider);
    final mono = AppTextStyle.footnote
        .of(context)
        .copyWith(fontFamily: 'Menlo', fontFamilyFallback: const ['monospace']);
    String name(String uuid) => nodes.node(uuid)?.displayName ?? (uuid.length > 8 ? uuid.substring(0, 8) : uuid);
    final byClient = {for (final r in task.results) r.client: r};
    return Scaffold(
      title: _title(task.command),
      primaryAction: IconButtonData(
        glyph: AppGlyphs.redo,
        tooltip: l10n.execTasksReuse,
        onPressed: () => Navigator.of(context).pop<ExecTaskReuse>((command: task.command, clients: task.clients)),
      ),
      body: SectionsView(
        children: [
          generateSection(
            title: l10n.execTasksCommand,
            items: [
              ListItem(
                title: SelectableText(task.command, style: mono),
                trailing: MinIconButtonTheme(
                  child: IconButton(
                    tooltip: l10n.copy,
                    icon: const GlyphIcon(AppGlyphs.copy),
                    onPressed: () => Dialogs.copy(task.command),
                  ),
                ),
              ),
            ],
          ),
          for (final uuid in task.clients)
            generateSection(
              title: name(uuid),
              items: [
                () {
                  final result = byClient[uuid];
                  if (result == null || !result.isFinished) {
                    return ListItem(
                      title: Text(l10n.execTasksNoResult, style: TextStyle(color: scheme.onSurfaceVariant)),
                    );
                  }
                  final output = result.output;
                  final code = result.exitCode;
                  return ListItem(
                    title: Row(
                      spacing: 8,
                      children: [
                        ManageBadge(
                          code == null ? '?' : l10n.execTasksExit(code),
                          color: code == 0 ? scheme.primary : scheme.error,
                        ),
                        Expanded(
                          child: Text(
                            Format.dateTime(result.finishedAt),
                            style: AppTextStyle.caption1.of(context).copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                        if (output.isNotEmpty)
                          MinIconButtonTheme(
                            child: IconButton(
                              tooltip: l10n.copy,
                              icon: const GlyphIcon(AppGlyphs.copy),
                              onPressed: () => Dialogs.copy(output),
                            ),
                          ),
                      ],
                    ),
                    subtitle: output.isEmpty
                        ? null
                        : SelectableText(
                            output.length > _displayLimit ? '${output.substring(0, _displayLimit)}…' : output,
                            style: mono,
                          ),
                  );
                }(),
              ],
            ),
        ],
      ),
    );
  }
}
