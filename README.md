# Columns for Omarchy

A keyboard-driven column file browser for the [Omarchy](https://omarchy.org/)
bar. Top/bottom bars show a small localized label (`Files` / `Arquivos`);
left/right bars show a compact folder icon that follows the bar's width and
foreground color. The popup starts with one column in your home directory and
grows as you navigate.

No sidebar, no breadcrumbs, no file preview. Just columns, the keyboard, and the
files.

![Three columns showing navigation from the home directory through Wallpapers and Aether to image files](preview.png)

### Columns grow as you navigate

| Start in your home directory | Enter a folder |
| --- | --- |
| ![One column listing the home directory](docs/screenshots/one-column.png) | ![Two columns showing Wallpapers and its Aether folder](docs/screenshots/two-columns.png) |

Entering `Aether` adds the third column shown above. The popup grows with the
path, then scrolls horizontally when it reaches the screen's available width.

## Features

- Starts in `$HOME` and can walk up to `/`.
- Columns open on demand, with no depth limit. The popup grows to fit them
  until it reaches the available screen width, then scrolls to the active column.
- Height follows the tallest open listing, capped by the available screen height;
  longer lists scroll vertically.
- Folders first, then files, both sorted A–Z (case-insensitive).
- Hidden files are not shown.
- Large directories are read outside the shell, in sorted pages of 128 entries.
  Search covers the whole directory, not just the current page.
- Type to filter the active column (case-insensitive); the columns to the right
  are discarded.
- Opens folders in the configured file manager (including Folio and Nautilus)
  and files in their default application through `xdg-open`.
- English and Brazilian Portuguese catalogs, loaded through Omarchy's
  translation component and following the shell's selected language.

## Requirements

- Omarchy 4.5 or newer with the Quickshell shell and its public plugin API.
- Python 3 available as `python3` on `PATH`.
- `xdg-open` and `uwsm-app` available on `PATH`, and a registered file manager
  such as Folio or Nautilus. Nautilus is optional.

Version **0.3.1** targets Omarchy 4.5 / 4.6+ and Qt 6.12. The current
validation uses Omarchy 4.6.0-1 / Qt 6.12.1; the previous release was also tested on 4.5.0-3.

## Install

```bash
omarchy plugin add https://github.com/silvioscs/omarchy-columns.git --enable
```

If the widget does not appear immediately, refresh the shell:

```bash
omarchy restart shell
```

Manual install:

```bash
git clone https://github.com/silvioscs/omarchy-columns.git \
  ~/.config/omarchy/plugins/omarchy-columns
omarchy plugin enable omarchy-columns
omarchy restart shell
```

The manifest defaults to the right section; an interactive installation may let
you choose another section. Move it later with:

```bash
omarchy bar move omarchy-columns --section right
```

## Update

```bash
omarchy plugin update omarchy-columns
```

The command shows the diff and asks before updating. Local modifications can
prevent a fast-forward update; preserve your edits before resolving them.

## Shortcut

Add this line to `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + E", "Columns", { panel = "omarchy-columns" })
```

Then reload Hyprland:

```bash
hyprctl reload
```

Check for conflicts first with `omarchy menu keybindings --print`. `SUPER + E`
was free on the installation used to develop this version. If you prefer a
modifier, `SUPER + CTRL + SHIFT + E` is a left-hand alternative; check it on your
machine too. `SUPER + CTRL + E` and `SUPER + SHIFT + E` are already assigned to
emojis and email on a standard Omarchy setup.

Replace the old Columns binding rather than keeping both. If your chosen key
already has an action, use `o.rebind(...)` instead of `o.bind(...)` to replace it.
After reloading, run `hyprctl configerrors` and confirm the output is empty.

The panel can also be driven from the command line:

```bash
omarchy-shell omarchy-columns toggle
omarchy-shell omarchy-columns show
omarchy-shell omarchy-columns hide
```

Or through the shell's own plugin routing:

```bash
omarchy-shell shell toggle omarchy-columns
```

## Usage

| Key | Action |
| --- | --- |
| `→` | Enter the selected folder into a new column |
| `←` / `Backspace` | Collapse the current column, or go to the parent folder |
| `↑` / `↓` | Move the selection |
| `Home` / `End` | First / last item in the current directory page |
| `PageUp` / `PageDown` | Move within the list; at the first / last row, load the previous / next directory page |
| `Enter` | Open the selected folder or file |
| Type | Filter the active column |
| `Esc` | Clear the filter; press again to close |

Mouse: **one click on a folder opens its next column**. Clicking the same
folder again reuses that column; choosing another branch replaces its descendants.
One click on a file selects it. Double-click opens the clicked destination in
its normal application. The wheel scrolls within the current directory page;
use the Previous/Next buttons at the bottom for more entries. The horizontal
viewport can be dragged and follows the active column during keyboard navigation.

Typing filters the whole active directory after a short debounce and can reduce
the popup's height. The filter
indicator has its own footer so it does not cover a one-row result. `Backspace`
navigates back; use `Esc` to clear the filter.

Folders and files are handed to the desktop's default applications through
`xdg-open`. Folders follow the `inode/directory` association: Folio on a standard
Omarchy 4.6 installation, or Nautilus when selected as the file manager. The
manager decides whether to reuse a window or open a new one. The popup closes
when the destination is handed off.

Check the current file manager with:

```bash
xdg-mime query default inode/directory
```

The plugin follows the current association at launch time and does not change it.

## Localization

The bar label and the small amount of popup text come from `i18n/` catalogs and
follow the language selected in Omarchy. To add a language, copy `i18n/en.json`
to the matching Omarchy language code and translate the values. Missing keys
fall back to English.

## Development

From an installed checkout, run the shell and QML checks:

```bash
PLUGIN_DIR="$HOME/.config/omarchy/plugins/omarchy-columns"
omarchy plugin validate "$PLUGIN_DIR"
qmllint -I "$OMARCHY_PATH/shell" "$PLUGIN_DIR"/*.qml
omarchy-shell shell rescanPlugins && omarchy plugin list --json
```

On Arch, `qmllint` may be installed at `/usr/lib/qt6/bin/qmllint` without being
on `PATH`; use that executable or add `/usr/lib/qt6/bin` to your command's path.
If plugin reload exceeds the shell's default IPC timeout, set
`OMARCHY_SHELL_IPC_TIMEOUT=30s` before the commands. Restart the shell if saved
QML changes have not taken effect.

Run the behavioral regressions (requires Python 3, Quickshell and Qt Quick Test):

```bash
cd "$PLUGIN_DIR"
bash tests/run.sh
```

The suite runs the production browser and its real directory-reader process
offscreen, with a replacement for the Omarchy host surface and desktop launcher.
It checks mouse navigation, large-directory paging and filtering, deep paths,
cache eviction, and desktop handoff arguments. A dispatcher regression uses
temporary desktop associations to verify both Folio and Nautilus without
changing user preferences. A separate memory regression
streams 100,000 synthetic entries and checks that the reader's Python allocation
peak stays below 1 MiB. Validate the installed panel visually as well: the test
host does not certify actual screen anchoring or external applications.

See [`SPEC.md`](SPEC.md) for the interaction contract and implementation notes.

### Directory reading and limits

Version 0.3.0 replaces full-directory QML arrays with an asynchronous Python
reader. Only the active column starts a reader; changing the request or closing
the popup cancels it. Each response contains at most 128 entries. Nearby columns
keep only their displayed page; off-screen pages and all pages on close are
released. The reader scans the directory for each request using a bounded heap,
so very large or slow directories can still take time. Requests time out after
10 seconds and display an error instead of blocking the shell.

Listings are snapshots: reopen the popup, change the filter or change page to
refresh. There is no background filesystem watcher. Paths containing spaces,
accents and `#` are covered by the regression suite; the previous `#` loading
limitation is fixed by the new reader.

### Validation — 9 December 2026

- Version 0.3.1: `omarchy plugin validate`, `qmllint` with the installed shell
  import path, and `rescanPlugins` followed by `plugin list --json` exited 0.
  QML lint has zero errors and still reports standalone import/property warnings.
- Python and offscreen browser regressions passed, including a real 10,000-file
  directory and the bounded-allocation check with 100,000 synthetic entries.
- Installed Omarchy 4.6.0-1 / Qt 6.12.1: single mouse clicks were verified
  through nested directories, including a fourth column. The themed widget preview
  was also rendered and inspected. Vertical-bar behavior is unchanged from 0.2.1.
- A folder opened from the installed panel was visually confirmed in Folio.
- Directory dispatch passed with Folio and Nautilus selected in isolated MIME
  configurations, including literal paths with spaces, accents, quotes and `#`.
- The Marketplace's current static checker reports zero errors and zero warnings.

### Marketplace review

The [human review on submission #16842](https://github.com/omacom/omarchy-plugin-marketplace/issues/16842#issuecomment-7428380496)
flagged full-directory copying and retained ancestor models in version 0.2.1.
Version 0.3.0 addresses that behavior with the bounded reader and page eviction.
Marketplace approval applies to a specific snapshot. See the submission for
its current approval and publication status; local checks alone do not grant
listing approval.

## Remove

```bash
omarchy plugin remove omarchy-columns
```

Remove its shortcut from `~/.config/hypr/bindings.lua` if you added one.

## License

MIT. See [`LICENSE`](LICENSE).

## Origem

Criado 100% com carinho e IA.
