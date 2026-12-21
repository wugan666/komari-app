import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart' show SharePlus, ShareParams, XFile;
import 'package:xterm/xterm.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../widgets/dialogs.dart';
import 'terminal_theme.dart';

/// Where a search found its text: from [startCol] of [startRow] to just
/// before [endCol] of [endRow], rows counted in the buffer, scrollback first.
@immutable
class TerminalMatch {
  const TerminalMatch(this.startRow, this.startCol, this.endRow, this.endCol);

  final int startRow;
  final int startCol;
  final int endRow;
  final int endCol;

  @override
  bool operator ==(Object other) =>
      other is TerminalMatch &&
      other.startRow == startRow &&
      other.startCol == startCol &&
      other.endRow == endRow &&
      other.endCol == endCol;

  @override
  int get hashCode => Object.hash(startRow, startCol, endRow, endCol);

  @override
  String toString() => 'TerminalMatch($startRow:$startCol-$endRow:$endCol)';
}

/// The rows of [buffer] grouped into logical lines, a long line's wrapped
/// rows with it: the first row of each and the row after its last.
Iterable<(int, int)> _logicalLines(Buffer buffer) sync* {
  final lines = buffer.lines;
  final height = lines.length;
  var row = 0;
  while (row < height) {
    var end = row + 1;
    while (end < height && lines[end].isWrapped) {
      end++;
    }
    yield (row, end);
    row = end;
  }
}

/// Feeds [cell] each character of a logical line's rows, an empty cell as a
/// space; the right half of a wide character holds no text of its own. The
/// last row stops at its last character, so trailing blanks are left out.
void _eachCell(Buffer buffer, int first, int end, void Function(int code, int row, int col, int width) cell) {
  for (var row = first; row < end; row++) {
    final line = buffer.lines[row];
    final length = row + 1 < end ? line.length : line.getTrimmedLength();
    for (var col = 0; col < length; col++) {
      final code = line.getCodePoint(col);
      final width = line.getWidth(col);
      if (code == 0) {
        if (col > 0 && line.getWidth(col - 1) == 2) continue;
        cell(0x20, row, col, 1);
      } else {
        cell(code, row, col, width < 1 ? 1 : width);
      }
    }
  }
}

int _fold(int code) {
  if (code < 0x80) return code >= 0x41 && code <= 0x5A ? code + 0x20 : code;
  final lower = String.fromCharCode(code).toLowerCase().runes;
  return lower.length == 1 ? lower.first : code;
}

/// Every place [query] appears in [buffer], oldest first, up to [limit];
/// a line wrapped over several rows is searched as one.
List<TerminalMatch> findInBuffer(Buffer buffer, String query, {bool caseSensitive = false, int limit = 5000}) {
  if (query.isEmpty) return const [];
  final needle = caseSensitive ? query : String.fromCharCodes(query.runes.map(_fold));
  final matches = <TerminalMatch>[];
  final text = StringBuffer();
  // The row, column and width of each UTF-16 unit of the text.
  final rows = <int>[];
  final cols = <int>[];
  final widths = <int>[];
  for (final (first, end) in _logicalLines(buffer)) {
    text.clear();
    rows.clear();
    cols.clear();
    widths.clear();
    _eachCell(buffer, first, end, (code, row, col, width) {
      final folded = caseSensitive ? code : _fold(code);
      text.writeCharCode(folded);
      for (var unit = folded > 0xFFFF ? 2 : 1; unit > 0; unit--) {
        rows.add(row);
        cols.add(col);
        widths.add(width);
      }
    });
    if (text.length < needle.length) continue;
    final haystack = text.toString();
    var at = haystack.indexOf(needle);
    while (at >= 0) {
      final last = at + needle.length - 1;
      matches.add(TerminalMatch(rows[at], cols[at], rows[last], cols[last] + widths[last]));
      if (matches.length >= limit) return matches;
      at = haystack.indexOf(needle, at + needle.length);
    }
  }
  return matches;
}

/// [buffer] as plain text, scrollback first: wrapped rows joined again,
/// trailing blanks and blank lines at the end left out.
String terminalText(Buffer buffer) {
  final lines = <String>[];
  final text = StringBuffer();
  for (final (first, end) in _logicalLines(buffer)) {
    text.clear();
    _eachCell(buffer, first, end, (code, row, col, width) => text.writeCharCode(code));
    lines.add(text.toString().trimRight());
  }
  while (lines.isNotEmpty && lines.last.isEmpty) {
    lines.removeLast();
  }
  return lines.isEmpty ? '' : [...lines, ''].join('\n');
}

/// Cmd+F, or Ctrl+Shift+F where Ctrl+F belongs to the shell.
bool isTerminalSearchShortcut(KeyEvent event) {
  if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.keyF) return false;
  final keyboard = HardwareKeyboard.instance;
  return keyboard.isMetaPressed || (keyboard.isControlPressed && keyboard.isShiftPressed);
}

/// Search in a terminal's scrollback: the matches of [query], the current one
/// highlighted and scrolled to the middle of the view. New output marks the
/// matches stale; the next step finds them again.
class TerminalSearch extends ChangeNotifier {
  TerminalSearch({required this.terminal, required this.controller, required this.scroll, required this.lineHeight});

  static const maxMatches = 5000;
  static const _color = Color(0x80FFD60A);
  static const _debounce = Duration(milliseconds: 150);

  final Terminal terminal;
  final TerminalController controller;

  /// The scroll controller given to the TerminalView.
  final ScrollController scroll;

  /// The view's row height, null before it's laid out.
  final double? Function() lineHeight;

  bool _open = false;
  String _query = '';
  bool _caseSensitive = false;
  List<TerminalMatch> _matches = const [];
  int _index = -1;
  bool _stale = false;
  Buffer? _buffer;
  TerminalHighlight? _highlight;
  CellAnchor? _from;
  CellAnchor? _to;
  Timer? _timer;
  bool _disposed = false;

  bool get isOpen => _open;
  String get query => _query;
  bool get caseSensitive => _caseSensitive;
  int get count => _matches.length;

  /// Which match is shown, from 1; 0 with none.
  int get position => _index + 1;

  /// Whether there were more matches than are kept.
  bool get capped => _matches.length >= maxMatches;

  void open() {
    if (_open) return;
    _open = true;
    terminal.addListener(_onOutput);
    if (_query.isNotEmpty) _run();
    _notify();
  }

  /// Ends the search and goes back to the bottom, where output appears.
  void close() {
    if (!_open) return;
    _open = false;
    _timer?.cancel();
    terminal.removeListener(_onOutput);
    _clearHighlight();
    _matches = const [];
    _index = -1;
    if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
    _notify();
  }

  set query(String query) {
    if (query == _query) return;
    _query = query;
    _timer?.cancel();
    _timer = Timer(_debounce, _run);
  }

  set caseSensitive(bool value) {
    if (value == _caseSensitive) return;
    _caseSensitive = value;
    _run(keep: true);
  }

  /// The match before the current one, older output; wraps to the newest.
  void previous() => _step(-1);

  /// The match after the current one; wraps to the oldest.
  void next() => _step(1);

  void _onOutput() {
    _stale = true;
    // On or off the alternate screen, the match is no longer in view.
    if (_highlight != null && !identical(terminal.buffer, _buffer)) {
      _clearHighlight();
      _matches = const [];
      _index = -1;
      _notify();
    }
  }

  /// Finds the matches again; with [keep], the current one stays the one
  /// at or after the old one, else it's the newest.
  void _run({bool keep = false, bool show = true}) {
    _timer?.cancel();
    if (_disposed || !_open) return;
    final from = _from;
    final at = keep && from != null && from.attached ? from.offset : null;
    final buffer = terminal.buffer;
    _buffer = buffer;
    _stale = false;
    _matches = findInBuffer(buffer, _query, caseSensitive: _caseSensitive, limit: maxMatches);
    if (_matches.isEmpty) {
      _index = -1;
    } else if (at != null) {
      final index = _matches.indexWhere(
        (match) => match.startRow > at.y || (match.startRow == at.y && match.startCol >= at.x),
      );
      _index = index < 0 ? _matches.length - 1 : index;
    } else {
      _index = _matches.length - 1;
    }
    if (show) _show();
  }

  void _step(int delta) {
    if (_disposed || !_open || _query.isEmpty) return;
    if (_timer?.isActive ?? false) {
      _run();
      return;
    }
    if (_stale || !identical(terminal.buffer, _buffer)) _run(keep: true, show: false);
    if (_matches.isEmpty) {
      _show();
      return;
    }
    final count = _matches.length;
    _index = _index < 0 ? (delta > 0 ? 0 : count - 1) : (_index + delta) % count;
    _show();
  }

  void _show() {
    _clearHighlight();
    if (_index >= 0 && _index < _matches.length) {
      final match = _matches[_index];
      final buffer = terminal.buffer;
      if (match.endRow < buffer.lines.length) {
        final from = _from = buffer.createAnchor(match.startCol, match.startRow);
        final to = _to = buffer.createAnchor(match.endCol, match.endRow);
        _highlight = controller.highlight(p1: from, p2: to, color: _color);
        _scrollTo(match.startRow);
      }
    }
    _notify();
  }

  void _scrollTo(int row) {
    final height = lineHeight();
    if (!scroll.hasClients || height == null || height <= 0) return;
    final position = scroll.position;
    final target = row * height - (position.viewportDimension - height) / 2;
    scroll.jumpTo(target.clamp(position.minScrollExtent, position.maxScrollExtent));
  }

  void _clearHighlight() {
    _highlight?.dispose();
    _from?.dispose();
    _to?.dispose();
    _highlight = null;
    _from = null;
    _to = null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Call before the [controller] is disposed: the highlight leaves it.
  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    if (_open) terminal.removeListener(_onOutput);
    _clearHighlight();
    super.dispose();
  }
}

/// The bar of a [TerminalSearch], over the terminal while it's open.
class TerminalSearchBar extends StatefulWidget {
  const TerminalSearchBar({super.key, required this.search, required this.onClose});

  final TerminalSearch search;

  /// Closes the search, giving the terminal back its focus.
  final VoidCallback onClose;

  @override
  State<TerminalSearchBar> createState() => _TerminalSearchBarState();
}

class _TerminalSearchBarState extends State<TerminalSearchBar> {
  late final _text = TextEditingController(text: widget.search.query);
  final _focus = FocusNode();

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      widget.onClose();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      // Up through older output, as the matches near the prompt come first.
      if (HardwareKeyboard.instance.isShiftPressed) {
        widget.search.next();
      } else {
        widget.search.previous();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final search = widget.search;
    final style = TerminalColors.mono(12, color: TerminalColors.secondary);
    return Container(
      decoration: const BoxDecoration(
        color: TerminalColors.chrome,
        border: Border(bottom: BorderSide(color: TerminalColors.border, width: 0.5)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 2, 4, 2),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Row(
          children: [
            const GlyphIcon(AppGlyphs.search, size: 14, color: TerminalColors.secondary),
            const SizedBox(width: 8),
            Expanded(
              child: Focus(
                onKeyEvent: _onKey,
                skipTraversal: true,
                child: TextField(
                  controller: _text,
                  focusNode: _focus,
                  autofocus: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.search,
                  style: TerminalColors.mono(14, color: TerminalColors.foreground),
                  onChanged: (value) => search.query = value,
                  // Keeps the field focused on the keyboard's search key.
                  onEditingComplete: () {},
                  onSubmitted: (_) => search.previous(),
                  decoration: InputDecoration.collapsed(
                    border: const NoInputBorder(),
                    hintText: l10n.terminalSearchHint,
                  ),
                ),
              ),
            ),
            ListenableBuilder(
              listenable: search,
              builder: (context, _) {
                final count = search.count;
                final label = search.query.isEmpty
                    ? ''
                    : count == 0
                    ? l10n.terminalSearchNoMatch
                    : [search.position, '/', count, if (search.capped) '+'].join();
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (label.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(label, style: style),
                      ),
                    _BarButton(
                      glyph: AppGlyphs.matchCase,
                      label: l10n.terminalSearchMatchCase,
                      active: search.caseSensitive,
                      onTap: () => search.caseSensitive = !search.caseSensitive,
                    ),
                    _BarButton(glyph: AppGlyphs.chevronUp, label: l10n.terminalSearchPrevious, onTap: search.previous),
                    _BarButton(glyph: AppGlyphs.chevronDown, label: l10n.terminalSearchNext, onTap: search.next),
                    _BarButton(glyph: AppGlyphs.close, label: l10n.close, onTap: widget.onClose),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({required this.glyph, required this.label, required this.onTap, this.active = false});

  final Glyph glyph;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: active ? true : null,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 34,
          height: 32,
          alignment: Alignment.center,
          decoration: active ? BoxDecoration(color: TerminalColors.key, borderRadius: BorderRadius.circular(8)) : null,
          child: GlyphIcon(glyph, size: 16, color: active ? TerminalColors.accent : TerminalColors.foreground),
        ),
      ),
    );
  }
}

/// Saves what [terminal] shows, scrollback included, as a .txt file named
/// after [name]: shared on Android and iOS, saved where the user picks on
/// the desktop.
Future<void> exportTerminalText(BuildContext context, Terminal terminal, {required String name}) async {
  final l10n = context.l10n;
  final text = terminalText(terminal.buffer);
  if (text.isEmpty) {
    Dialogs.banner(l10n.terminalExportEmpty, level: BannerLevel.warning);
    return;
  }
  final safeName = name.trim().replaceAll(RegExp(r'[^\w.-]+'), '_');
  final fileName = [
    ['terminal', if (safeName.isNotEmpty) safeName, DateFormat('yyyyMMdd-HHmmss').format(DateTime.now())].join('-'),
    'txt',
  ].join('.');
  final bytes = utf8.encode(text);
  try {
    if (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS) {
      final box = context.findRenderObject();
      final origin = box is RenderBox && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
      final folder = await getTemporaryDirectory();
      final file = File([folder.path, fileName].join(Platform.pathSeparator));
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/plain')],
          sharePositionOrigin: origin,
        ),
      );
    } else {
      final saved = await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType: 'text/plain',
        dialogTitle: l10n.terminalExportTitle,
      );
      if (saved != null) Dialogs.success(l10n.terminalExportSaved(saved.toFilePath()));
    }
  } catch (error) {
    Dialogs.error(error);
  }
}
