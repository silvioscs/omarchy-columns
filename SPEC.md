# Columns — specification

## Purpose

`omarchy-columns` is an Omarchy bar widget that opens a keyboard-first column
file browser. It is intentionally small: a localized label on horizontal bars,
a folder icon on vertical bars, and a popup with directory columns. The goal is
fast keyboard navigation with the least amount of chrome.

This document describes version **0.3.1**. The public shell contract is the
compatibility target for Omarchy 4.5 / 4.6+ and Qt 6.12. Current validation runs
on Omarchy 4.6.0-1 / Qt 6.12.1; the previous release was tested on 4.5.0-3.

## Non-goals

- No sidebar, toolbar, breadcrumb bar, or file preview.
- No file operations (copy, rename, delete, drag and drop).
- No hidden files or "show hidden" setting.
- No replacement for the configured file manager; it is a launcher and navigator.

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
- An incremental list model preserves existing panes when a new column is
  appended. Only pages near the viewport or in the active column remain resident.
- The active column is marked with a subtle border.
- A filter badge has a reserved footer while a filter is active. Large
  directories also show Previous/Next page buttons below their list. Neither
  footer overlaps the rows; filtering can resize the popup.

## Directory listing

- `DirectoryPage.qml` starts the local `list-directory.py` helper through
  Quickshell's `Process`, passing paths, filters and cursors as argument-vector
  elements. No shell command interpolation or network access is used.
- The helper uses `os.scandir` and a bounded heap of at most 129 candidate records
  to produce a page of at most 128 entries. It does not materialize the entire
  directory. Directories sort before files, then by lowercase name and original
  name as a deterministic tie-breaker. Hidden names and non-file/non-directory
  entries are excluded; links to files and directories remain navigable.
- Filtering happens in the helper over the whole directory, case-insensitively.
  Each page request scans the directory again. Heap storage is O(128); scan time
  remains dependent on directory size and filesystem latency.
- Only the active, open, resident column can run a reader. A 150 ms debounce
  coalesces requests. A generation token rejects stale responses. Switching
  columns, changing the query, removing a pane or closing cancels the worker.
- Each resident pane retains at most 128 entries. Panes outside the viewport
  and its one-column margins release their data; closing releases every page.
  Logical paths and selections remain available for navigation.
- Responses above 512 KiB or with more than 128 entries are rejected. A 10 second
  deadline terminates a slow worker and displays a localized read error.
- Loading, empty and error states are distinct. Listings are snapshots, with no
  persistent filesystem watcher; re-opening, filtering or paging reads again.
- File names use `Text.PlainText`; spaces, accents, markup-shaped names and `#`
  are treated literally. The prior `#` path-loading limitation is covered by
  the new regression suite.

## Navigation

| Input | Behavior |
| --- | --- |
| `→` | Enter the selected directory as a new column; select its first entry once it loads |
| `←` / `Backspace` | Collapse the active column; from the first column, go to the parent directory |
| `↑` / `↓` | Move the selection by one row |
| `Home` / `End` | Select the first / last entry on the current directory page |
| `PageUp` / `PageDown` | Move within the visible list; at the first / last row, request the previous / next directory page |
| `Enter` | Open the selected destination |
| Printable text | Append to the active column's filter |
| `Esc` | Clear the filter if present; otherwise close the popup |

Details:

- Going up from the first column keeps the child directory selected in the
  parent listing; the folder just left remains selected when present on the page.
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

- One click on a directory selects it and immediately opens the next column.
  Clicking the same ancestor directory reuses its existing child column.
  Selecting another branch discards the stale descendants.
- One click on a file selects it and makes its column active.
- Double-click opens the clicked destination, even if its first click has
  changed the active column. It must never open the newly selected child instead.
- The wheel scrolls the displayed page. Previous/Next buttons load another page.
  The horizontal viewport can be dragged when its content exceeds its width and
  follows the active column after layout.

## Destinations

When a destination is committed (Enter or double-click):

1. The popup closes.
2. The exact absolute destination path is passed as a single argument to
   `uwsm-app -- xdg-open <path>`, for both directories and files.
3. Directories follow the system's `inode/directory` association, including
   `folio.desktop` and `org.gnome.Nautilus.desktop`. Files use their MIME handler.
   The plugin neither changes this preference nor requires a particular manager.

Window reuse or creation follows the configured application's normal behavior.
The Omarchy `files` launcher is not used: it always launches Folio rather than
following the user's directory association, and it does not forward the path.

## Localization

- Catalogs live in `i18n/` and are read through `Commons.Translations`.
- Shipped languages: `en` and `pt-BR`.
- Keys:
  - `bar.label` — widget label.
  - `bar.tooltip` — hover tooltip.
  - `panel.empty` — empty directory message.
  - `panel.filter` — filter badge prefix.
  - `panel.loading`, `panel.error` — directory request status.
  - `panel.previous`, `panel.next` — directory page controls.
- Displayed strings use `Text.PlainText`.
- Shell language changes take effect without restarting the shell.

## Files

| File | Responsibility |
| --- | --- |
| `manifest.json` | Omarchy plugin metadata and bar-widget entry point |
| `BarWidget.qml` | Horizontal label / vertical icon, popup loader, facade injection, IPC target |
| `Panel.qml` | Popup, browser state machine, keyboard handling, launching |
| `ColumnPane.qml` | One bounded directory page, request lifecycle, rows and page controls |
| `DirectoryPage.qml` | Cancellable process, response validation and timeout |
| `list-directory.py` | Streaming scan, filter, sorted cursor pagination |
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

`bash tests/run.sh` combines Python unit tests with an offscreen Quickshell
config that loads the production panel, columns and real reader process.
The Omarchy host surface, theme and desktop launcher are test doubles.

Coverage includes:

1. Sorted pages forward/backward without duplicate entries, hidden-file exclusion,
   whole-directory filtering, empty/missing paths, literal names, and a lazy
   100,000-entry scan with a Python allocation peak below 1 MiB.
2. Single mouse clicks through synthetic nested directories, five columns, reusing an ancestor, width overflow, off-screen page eviction and back.
3. A real 10,000-file directory: 128-entry pages, keyboard paging, filtering to
   a match beyond the first page, rapid filter replacement and an event-loop
   heartbeat. A heartbeat gap of 1 second or more fails the test.
4. Single-click file selection, file/folder double-click handoff arguments,
   popup closure and release of cached pages.
5. The real `xdg-open` dispatcher with isolated XDG configuration: both Folio
   and Nautilus registered, alternating the selected directory handler, and
   a literal destination containing spaces, accents, quotes and `#` passed intact.
   Test handlers record arguments; user preferences remain untouched.

Desktop launch arguments are checked by recording test handlers; this does not certify a real
file-manager window or external file handler. The host is also a test double, so
actual screen anchoring and global shortcut need installed-desktop checks.

See [issue #1](https://github.com/silvioscs/omarchy-columns/issues/1) for the
adaptive-layout acceptance scope. The [Marketplace human review](https://github.com/omacom/omarchy-plugin-marketplace/issues/16842#issuecomment-7428380496)
flagged full-directory work on the shell thread in 0.2.1. The 0.3.0 reader
addresses that concern. Approval and publication status for each snapshot are
tracked in the submission.

## Validation evidence — 9 December 2026

For version 0.3.1 on Omarchy 4.6.0-1 / Qt 6.12.1:

| Check | Result |
| --- | --- |
| `omarchy plugin validate` | Exit 0 for working and installed directories |
| `qmllint -I "$OMARCHY_PATH/shell" *.qml` | Exit 0, zero errors; standalone import/property warnings remain |
| `rescanPlugins` and `plugin list --json` | Exit 0, Columns discovered and enabled; IPC timeout set to 30s |
| Python and offscreen Quickshell suite | Passed, including real 10,000-file paging/search and bounded allocations for 100,000 synthetic entries |
| Directory MIME dispatch | Folio and Nautilus both selected successfully in isolated configurations; exact path preserved |
| Installed mouse navigation | Single-click navigation through nested directories; fourth column displayed |
| Themed widget preview | Rendered with `omarchy agent look plugin` and visually inspected |
| Marketplace static checker | Compatible: zero errors, zero warnings, four runtime QML files scanned, preview present |

An installed-panel folder launch was visually confirmed in Folio; the temporary
window was closed afterward. Nautilus dispatch is covered by the recording test
handler, not by a real Nautilus window. This pass does not repeat the previous
release's vertical-bar placement tests. Maintainer listing approval remains
separate from these results.

## Preview assets

The user-supplied screenshots show the popup expanding from one to two and
three columns while navigating `Wallpapers/Aether`. The three-column image is
the root `preview.png` expected by the Marketplace; the smaller states appear
in the README. The original PNGs are used without alteration. They illustrate
the interface and do not change the runtime behavior or plugin version.
