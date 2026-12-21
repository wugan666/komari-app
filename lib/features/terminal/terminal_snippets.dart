import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/status.dart';
import 'terminal_theme.dart';

/// 本地保存的命令片段（JSON 存在 prefs 的 terminal.snippets，格式与 Swift 版一致）
@immutable
class TerminalSnippet {
  const TerminalSnippet({required this.id, required this.name, required this.command});

  factory TerminalSnippet.create({required String name, required String command}) =>
      TerminalSnippet(id: _newId(), name: name, command: command);

  static TerminalSnippet? fromJson(Object? json) {
    if (json is! Map) return null;
    final command = json['command'];
    if (command is! String) return null;
    final id = json['id'];
    final name = json['name'];
    return TerminalSnippet(id: id is String && id.isNotEmpty ? id : _newId(), name: name is String ? name : '', command: command);
  }

  final String id;
  final String name;
  final String command;

  /// 菜单里显示的名称：没有名称时取命令第一行
  String get title {
    final trimmed = name.trim();
    if (trimmed.isNotEmpty) return trimmed;
    final firstLine = command.split(RegExp(r'[\r\n]')).firstWhere((l) => l.trim().isNotEmpty, orElse: () => command);
    return firstLine.length > 40 ? '${firstLine.substring(0, 40)}…' : firstLine;
  }

  TerminalSnippet copyWith({String? name, String? command}) =>
      TerminalSnippet(id: id, name: name ?? this.name, command: command ?? this.command);

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'command': command};

  static String _newId() {
    final r = math.Random.secure();
    String hex(int n) => List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
    return '${hex(8)}-${hex(4)}-4${hex(3)}-${(8 + r.nextInt(4)).toRadixString(16)}${hex(3)}-${hex(12)}'.toUpperCase();
  }
}

/// 命令片段列表，改动后立即写回 prefs
class TerminalSnippetStore extends ValueNotifier<List<TerminalSnippet>> {
  TerminalSnippetStore(this._prefs) : super(_load(_prefs));

  static const prefsKey = 'terminal.snippets';

  final SharedPreferences _prefs;

  static List<TerminalSnippet> _load(SharedPreferences prefs) {
    final raw = prefs.getString(prefsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return List.unmodifiable(list.map(TerminalSnippet.fromJson).whereType<TerminalSnippet>());
    } catch (_) {
      return const [];
    }
  }

  void _save(List<TerminalSnippet> list) {
    value = List.unmodifiable(list);
    _prefs.setString(prefsKey, jsonEncode([for (final s in list) s.toJson()]));
  }

  void add(TerminalSnippet snippet) => _save([...value, snippet]);

  void update(TerminalSnippet snippet) => _save([for (final s in value) s.id == snippet.id ? snippet : s]);

  void remove(String id) => _save([for (final s in value) if (s.id != id) s]);
}

/// 管理命令片段：点按运行，新增、编辑、删除。
class TerminalSnippetsPage extends StatelessWidget {
  const TerminalSnippetsPage({super.key, required this.store, required this.onRun});

  final TerminalSnippetStore store;
  final ValueChanged<TerminalSnippet> onRun;

  Future<void> _edit(BuildContext context, [TerminalSnippet? snippet]) async {
    final result = await showFormSheet<TerminalSnippet>(
      context: context,
      builder: (_) => TerminalSnippetEditor(snippet: snippet),
    );
    if (result == null) return;
    if (snippet == null) {
      store.add(result);
    } else {
      store.update(result);
    }
  }

  Future<void> _delete(BuildContext context, TerminalSnippet snippet) async {
    final l10n = context.l10n;
    final ok = await Dialogs.confirm(
      message: l10n.terminalSnippetDeleteMessage(snippet.title),
      destructive: true,
      confirmText: l10n.delete,
    );
    if (ok) store.remove(snippet.id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      title: l10n.terminalSnippets,
      primaryAction: IconButtonData(
        glyph: AppGlyphs.add,
        tooltip: l10n.terminalSnippetNew,
        onPressed: () => _edit(context),
      ),
      body: ValueListenableBuilder<List<TerminalSnippet>>(
        valueListenable: store,
        builder: (context, list, _) {
          if (list.isEmpty) {
            return EmptyView(
              label: l10n.terminalNoSnippets,
              description: l10n.terminalSnippetsFooter,
              illustration: NullStatusIllustration.scripts,
              action: FilledButton(onPressed: () => _edit(context), child: Text(l10n.terminalSnippetNew)),
            );
          }
          final secondary = context.colorScheme.onSurfaceVariant;
          return SectionsView(children: [
            generateSection(
              footer: l10n.terminalSnippetsFooter,
              items: [
                for (final snippet in list)
                  ListItem(
                    title: Text(snippet.title),
                    subtitle: Text(
                      snippet.command,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TerminalColors.mono(12, color: secondary),
                    ),
                    trailing: MinIconButtonTheme(
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                          tooltip: l10n.edit,
                          icon: const GlyphIcon(AppGlyphs.edit),
                          onPressed: () => _edit(context, snippet),
                        ),
                        IconButton(
                          tooltip: l10n.delete,
                          icon: const GlyphIcon(AppGlyphs.delete),
                          onPressed: () => _delete(context, snippet),
                        ),
                      ]),
                    ),
                    onTap: () {
                      onRun(snippet);
                      Navigator.of(context).maybePop();
                    },
                  ),
              ],
            ),
          ]);
        },
      ),
    );
  }
}

/// 新建 / 编辑一个命令片段；保存时返回结果
class TerminalSnippetEditor extends StatefulWidget {
  const TerminalSnippetEditor({super.key, this.snippet});

  final TerminalSnippet? snippet;

  @override
  State<TerminalSnippetEditor> createState() => _TerminalSnippetEditorState();
}

class _TerminalSnippetEditorState extends State<TerminalSnippetEditor> {
  late final TextEditingController _name = TextEditingController(text: widget.snippet?.name ?? '');
  late final TextEditingController _command = TextEditingController(text: widget.snippet?.command ?? '');
  final _commandFocus = FocusNode();
  bool _attempted = false;

  @override
  void dispose() {
    _name.dispose();
    _command.dispose();
    _commandFocus.dispose();
    super.dispose();
  }

  void _save() {
    final command = _command.text.trim();
    if (command.isEmpty) {
      setState(() => _attempted = true);
      _commandFocus.requestFocus();
      return;
    }
    final name = _name.text.trim();
    final existing = widget.snippet;
    Navigator.of(context).pop(
      existing == null
          ? TerminalSnippet.create(name: name, command: command)
          : existing.copyWith(name: name, command: command),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final invalid = _attempted && _command.text.trim().isEmpty;
    return Scaffold(
      title: widget.snippet == null ? l10n.terminalSnippetNew : l10n.terminalSnippetEdit,
      confirmationAction: IconButtonData(glyph: AppGlyphs.check, tooltip: l10n.save, onPressed: _save),
      body: SectionsView(
        shrinkWrap: true,
        bottom: 20,
        children: [
          generateSection(items: [
            FormRow(
              title: l10n.terminalSnippetName,
              trailing: FormRowTextField(
                controller: _name,
                hintText: l10n.terminalSnippetNameHint,
                textInputAction: TextInputAction.next,
                onFieldSubmitted: (_) => _commandFocus.requestFocus(),
              ),
            ),
          ]),
          generateSection(
            title: l10n.terminalSnippetCommand,
            footer: invalid ? l10n.terminalSnippetCommandRequired : l10n.terminalSnippetsFooter,
            last: true,
            items: [
              DecorationListItem(
                invalid: invalid,
                title: TextField(
                  controller: _command,
                  focusNode: _commandFocus,
                  autofocus: widget.snippet == null,
                  minLines: 3,
                  maxLines: 8,
                  keyboardType: TextInputType.multiline,
                  autocorrect: false,
                  enableSuggestions: false,
                  enableIMEPersonalizedLearning: false,
                  smartDashesType: SmartDashesType.disabled,
                  smartQuotesType: SmartQuotesType.disabled,
                  style: TerminalColors.mono(15, color: context.colorScheme.onSurface),
                  onChanged: (_) {
                    if (_attempted) setState(() {});
                  },
                  decoration: const InputDecoration.collapsed(border: NoInputBorder(), hintText: 'uptime'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
