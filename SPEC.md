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
- The browser starts at `$HOME` each time the popup opens, falling back to `/`
  when `HOME` is unavailable.
- The popup stays loaded while the shell runs; opening and closing reuses it.

## Layout

- Fixed popup size: roughly three columns wide and one browser page tall,
  fitted to the screen by `KeyboardPanel`.
- Each column has its own list, selection, and scroll position.
- Opening a folder adds a new column to the right. Going back removes the
  current column.
- When more than three columns are open, the view scrolls horizontally so the
  active column stays visible.
- The active column is marked with a subtle border.
- The only chrome is a floating filter badge in the bottom-left corner while a
  filter is active. It overlays the content so the popup never resizes while
  typing.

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

- Click a row to select it and make its column active.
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

## Validation checklist

- [x] `omarchy plugin validate` passes.
- [x] Opens from the bar label and from IPC.
- [x] Opens with `SUPER + ALT + E` (registered in Hyprland).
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
