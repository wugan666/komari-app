# xterm.dart 4.0.0, patched for Komari

Vendored from https://github.com/TerminalStudio/xterm.dart (MIT, see LICENSE).
Changes are marked `komari:` in the source:

- CSI parsing: an empty parameter counts as 0; colon sub-parameters
  (`38:2::r:g:b`, `4:3`) are understood; a sequence with an intermediate
  byte or a private marker the parser doesn't know is dropped instead of
  running as the plain sequence with the same final byte (`CSI > 4 ; 2 m`
  used to turn on underline + faint, `CSI ? 1049 r` set a scroll region).
- `CSI Ps H` with one parameter moves to that row (it went home), and
  CUP / VPA / IL / DL / DCH / SU / SD / ECH / ICH treat 0 as 1.
- Added HPR (`a`), VPR (`e`), HPA (`` ` ``), CHT (`I`), SCOSC / SCORC
  (`CSI s` / `CSI u`).
- SGR 38 / 48 no longer throw on missing arguments; 58 (underline colour)
  and 53 / 55 / 59 are skipped.
- DCS, SOS, PM and APC strings are consumed and dropped instead of printed.
- `CSI 1 K` / `CSI 1 J` erase the cell under the cursor too (tmux left a
  stray column at the edge of a pane).
- Leaving the alternate screen (`CSI ? 1049 l`) restores the cursor.
- Mode 2026 (synchronized output): repaints wait for the end of a frame
  (200 ms at most).
- DECRQM (`CSI ? Ps $ p`) is answered.
- `TerminalView.resizeDebounce`: after the first size, the terminal resizes
  only once the view keeps a size for that long.
- `unicodeV11` (character widths) is exported, for the app's local line
  editor.
