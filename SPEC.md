# Columns — specification

## Purpose

`omarchy-columns` is an Omarchy bar widget that opens a keyboard-first column
file browser. It is intentionally small: a localized label on horizontal bars,
a folder icon on vertical bars, and a popup with directory columns. The goal is
fast keyboard navigation with the least amount of chrome.

This document describes version **0.2.1**. The public shell contract is the
compatibility target for Omarchy 4.5 / 4.6+; runtime evidence currently comes
from Omarchy 4.5.0-3 with Qt 6.12.0.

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

## Shell integration contract

- The widget extends `Ui.BarWidget`, with a qualified `qs.Ui` import to avoid
  ambiguity with the entry point's own filename. Its `bar`, `settings`,
  `vertical`, `barSize` and `fixedEdge` values follow the installed base API.
- The host supplies the public `PluginBarApi` facade. The plugin does not look
  up other plugins' services or depend on raw host-Bar or registry internals.
- `WidgetButton` inherits the host's foreground, font and active-color handling,
  including transparent bars. The browser's palette references use
  `Commons.Color`, qualified for Qt 6.12; sizing and motion use `Style` tokens.
- The widget forwards `open`, `close`, `opened` and popout-switch behavior to
  its panel. The panel receives the current bar facade, settings and button
  anchor after loading and when injected properties change.
- The browser runs inside the existing `omarchy-shell` process. It does not
  start another Quickshell instance.
- The manifest declares schema version 1, the bar-widget entry point and a
  valid `right` default section. Keep the existing plugin ID to preserve
  installed placements and shortcuts.

References: [shell contract](https://github.com/omacom/omarchy/blob/quattro/docs/omarchy-shell.md)
and the installed `shell/Ui/PluginBarApi.qml`, `BarWidget.qml`, `WidgetButton.qml`
and `KeyboardPanel.qml`. The reference documentation is not included in every
installed Omarchy package; inspect local runtime APIs before changing code.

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
- The wheel scrolls within a directory. The horizontal viewport can be dragged
  when its content exceeds its width and follows the active column after layout.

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
| `BarWidget.qml` | Horizontal label / vertical icon, popup loader, facade injection, IPC target |
| `Panel.qml` | Popup, browser state machine, keyboard handling, launching |
| `ColumnPane.qml` | One directory column: model, filtering, sorting, rows |
| `i18n/en.json` | English strings |
| `i18n/pt-BR.json` | Brazilian Portuguese strings |
| `preview.png` | Marketplace preview and README illustration of three-column navigation |
| `docs/screenshots/` | User-supplied screenshots of the one- and two-column states |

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

The automated cases are:

1. Navigate through five columns with spaces and accented names, preserve the
   initial pane, keep the active column visible under width overflow, then
   return and shrink the viewport.
2. Filter to a short result without overlapping the footer, enter an empty
   folder, navigate a 40-row list, filter to no matches and clear the filter.
3. Select a different ancestor branch, handle an HTML-shaped filename literally,
   and verify the file handoff arguments and panel closure.

The launch helper is a spy in this suite: it verifies the argument vector, not
the behavior of a real Nautilus window or external file handler. The host
surface is also a test double; it does not certify real screen anchoring.

See [issue #1](https://github.com/silvioscs/omarchy-columns/issues/1) for the
adaptive-layout specification and acceptance scope.

## Validation evidence — 4 December 2026

These are results for version 0.2.1, not a guarantee for every future shell
release or configuration. Reproduction commands are in the README.

| Check | Recorded result |
| --- | --- |
| `omarchy plugin validate` | Exit 0 |
| `qmllint` 6.12.0 with `-I "$OMARCHY_PATH/shell"` | Exit 0; zero errors, 87 warnings about imports, dynamic properties and component context |
| Supplementary lint with the real shell modules mapped to `qs` | Exit 0; 40 remaining property/context warnings |
| `rescanPlugins` followed by `omarchy plugin list --json` | Exit 0; plugin discovered and enabled, using `OMARCHY_SHELL_IPC_TIMEOUT=30s` |
| Behavioral QML suite | Three test cases passed, plus initialization and cleanup |
| Installed desktop | Top-bar label; left/right folder icon and popup placement; original bar configuration restored |
| Navigation and sizing | Geonav reached in the fourth column; ten-column overflow kept the active column visible; compact filtered result and screen height limit checked |
| Marketplace's current static checker | Zero errors and zero warnings, including the root `preview.png` supplied by the user |

The static Marketplace result does not mean a listing has been approved or
verified by its maintainers. A running Omarchy 4.6+ installation and bottom-bar
placement have not been visually tested in this validation pass.

## Preview assets

The user-supplied screenshots show the popup expanding from one to two and
three columns while navigating `Wallpapers/Aether`. The three-column image is
the root `preview.png` expected by the Marketplace; the smaller states appear
in the README. The original PNGs are used without alteration. They illustrate
the interface and do not change the runtime behavior or plugin version.

## Known limitation

An exploratory check of a directory containing `#` in its name did not load
the listing. The cause has not been diagnosed, and no regression or Qt-specific
cause has been established. The delivered suite covers spaces and accents,
but does not cover that case.
