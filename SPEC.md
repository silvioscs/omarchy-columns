# Columns — specification

## Purpose

`omarchy-columns` is an Omarchy bar widget that opens a keyboard-first column
file browser. It is intentionally small: a single localized label on the bar and
a popup with directory columns. The goal is fast keyboard navigation with the
least amount of chrome.

## Non-goals

- No sidebar, toolbar, breadcrumb bar, or file preview.
- No file operations (copy, rename, delete, drag and drop).
- No hidden files or "show hidden" setting.
- No replacement for Nautilus; it is a launcher and navigator.

## Entry point and state

- Plugin id: `omarchy-columns`.
- Kind: `bar-widget`.
- Bar label: `bar.label` from the translation catalog.
- On vertical bars, the bar entry uses a theme-colored folder glyph instead of
  the wide label. Its width follows `BarWidget.barSize` and its height follows
  `Style.bar.iconSlot`; the inherited `vertical` property comes from PluginBarApi.
- The entry has no inline drawer or expanding label on vertical bars, so its
  `fixedEdge` does not change its content alignment. KeyboardPanel handles popup
  anchoring for top, bottom, left and right bars through the public bar facade.
- The browser starts at `$HOME` each time the popup opens, falling back to `/`
  when `HOME` is unavailable.
- The popup stays loaded while the shell runs; opening and closing reuses it.

## Layout

- The popup starts one column wide and adds columns on demand. Each column
  prefers 230 style-scaled pixels; `KeyboardPanel` caps the card to the monitor.
- Height follows the tallest open listing (at least one row), capped only by
  the available monitor height. Each long list scrolls vertically.
- Each column has its own list, selection, and scroll position.
- Opening a folder adds a new column to the right. Going back removes the
  current column.
- There is no depth limit. When the columns exceed the screen width, the view
  scrolls horizontally to keep the entire active column visible, after layout.
- An incremental list model preserves existing panes and their asynchronous models
  when a new column is appended.
- The active column is marked with a subtle border.
- The only chrome is a filter badge in a reserved footer while a filter is
  active. It cannot overlap even a one-row result; filtering can resize the popup.

## Directory listing

- `FolderListModel` from `Qt.labs.folderlistmodel` reads each directory.
- `showHidden: false`, `showDot: false`, `showDotDot: false`.
- Directories are listed before files; within each group names are sorted
  case-insensitively A–Z.
- Filtering is done in JavaScript over all entries because
  `FolderListModel.nameFilters` does not filter directories.
- The empty state (`panel.empty`) is shown only after the model reports
  `FolderListModel.Ready` and the filtered list is empty.
- File names are rendered with `Text.PlainText` so file names that look like
  markup are never interpreted as rich text.

## Navigation

| Input | Behavior |
| --- | --- |
| `→` | Enter the selected directory as a new column; select its first entry once it loads |
| `←` / `Backspace` | Collapse the active column; from the first column, go to the parent directory |
| `↑` / `↓` | Move the selection by one row |
| `Home` / `End` | Select the first / last entry |
| `PageUp` / `PageDown` | Move the selection by a page |
| `Enter` | Open the selected destination |
| Printable text | Append to the active column's filter |
| `Esc` | Clear the filter if present; otherwise close the popup |

Details:

- Going up from the first column keeps the child directory selected in the
  parent listing (for example `~` → `/home` selects `scs`, then `/home` → `/`
  selects `home`).
- Typing a filter clears every column to the right of the active one and selects
  the first match in the active column.
- `Backspace` is a navigation key, not a text-editing key, matching the
  requirement that `←` and `Backspace` both collapse columns. `Esc` is the way
  to clear a filter.
- At `/`, going up is a no-op.
- Keyboard handling is a custom `Keys.onPressed` on the panel's focus scope.
  `PanelKeyCatcher` is not used because it consumes `j`, `k`, `h`, `l` and `x`,
  which must be available for typing filters.

## Mouse

- Click a row to select it and make its column active. Selecting a different
  entry in an ancestor column discards its stale descendants.
- Double-click a row to open it.
- The wheel scrolls the column list; the horizontal view follows the active
  column automatically.

## Destinations

When a destination is committed (Enter or double-click):

1. The popup closes.
2. A directory is opened in a new Nautilus window:
   `uwsm-app -- nautilus --new-window <path>`.
3. A file is opened with the desktop's default handler:
   `uwsm-app -- xdg-open <path>`.

`omarchy-launch-nautilus` is not used because it ignores path arguments and
always opens the default location.

## Localization

- Catalogs live in `i18n/` and are read through `Commons.Translations`.
- Shipped languages: `en` and `pt-BR`.
- Keys:
  - `bar.label` — widget label.
  - `bar.tooltip` — hover tooltip.
  - `panel.empty` — empty directory message.
  - `panel.filter` — filter badge prefix.
- Displayed strings use `Text.PlainText`.
- Shell language changes take effect without restarting the shell.

## Files

| File | Responsibility |
| --- | --- |
| `manifest.json` | Omarchy plugin metadata and bar-widget entry point |
| `BarWidget.qml` | Bar label, popup loader, injection, IPC target |
| `Panel.qml` | Popup, browser state machine, keyboard handling, launching |
| `ColumnPane.qml` | One directory column: model, filtering, sorting, rows |
| `i18n/en.json` | English strings |
| `i18n/pt-BR.json` | Brazilian Portuguese strings |

## IPC

The panel base's own IPC is disabled (`ipcTarget` is empty). `BarWidget.qml`
owns the `omarchy-columns` target:

- `show` / `open`
- `hide` / `close`
- `toggle`

The shell also routes `omarchy-shell shell toggle omarchy-columns` through the
live bar widget, which is what the recommended Hyprland binding uses.

## Regression coverage

`bash tests/run.sh` runs the production panel and directory columns against real
temporary directories with Qt Quick Test. The host surface and styling are test
doubles; directory loading, filtering, navigation, selection, launching arguments
and list geometry use the production components. Tests cover more than three
levels, screen-width overflow, contraction, short/tall/empty lists, branch
changes, literal filenames and desktop handoff. Actual Omarchy geometry and the
global shortcut must also be checked on the installed desktop.

See [issue #1](https://github.com/silvioscs/omarchy-columns/issues/1) for the
adaptive-layout specification and acceptance scope.

## Validation checklist

- [x] `omarchy plugin validate` passes.
- [x] Opens from the bar label and from IPC.
- [x] Opens with `SUPER + E` (registered in Hyprland).
- [x] Starts in `$HOME`.
- [x] Folders first, then files, case-insensitive A–Z.
- [x] Hidden files are absent.
- [x] `→` opens the next column and selects its first row.
- [x] `←` / `Backspace` collapse columns and then walk up to `/`.
- [x] `↑` / `↓`, `Home` / `End`, `PageUp` / `PageDown` move the selection.
- [x] Typing filters case-insensitively and trims columns to the right.
- [x] `Esc` clears the filter, then closes the popup.
- [x] `Enter` opens a folder in Nautilus and a file through `xdg-open`.
- [x] The popup closes after opening a destination.
- [x] Horizontal scrolling follows deeper columns.
