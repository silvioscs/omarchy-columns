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
- Type to filter the active column (case-insensitive); the columns to the right
  are discarded.
- Opens in the desktop's normal tools: folders in a new Nautilus window, files
  through `xdg-open`.
- English and Brazilian Portuguese catalogs, loaded through Omarchy's
  translation component and following the shell's selected language.

## Requirements

- Omarchy 4.5 or newer with the Quickshell shell and its public plugin API.
- `nautilus`, `xdg-open` and `uwsm-app` available on `PATH` (all standard on
  Omarchy).

Version **0.2.1** was tested on **Omarchy 4.5.0-3 / Qt 6.12.0**. Compatibility
with 4.6+ follows the documented public shell contract and the Marketplace's
current static checker; it has not been tested on a running 4.6 installation.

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
| `Home` / `End` | First / last item |
| `PageUp` / `PageDown` | Move one page |
| `Enter` | Open the selected folder or file |
| Type | Filter the active column |
| `Esc` | Clear the filter; press again to close |

Mouse: click selects; choosing a different entry in an ancestor column discards
its descendants. Double-click opens the destination in its normal application.
The wheel scrolls within a directory; the horizontal viewport can be dragged
and follows the active column during keyboard navigation.

Typing filters the active column and can reduce the popup's height. The filter
indicator has its own footer so it does not cover a one-row result. `Backspace`
navigates back; use `Esc` to clear the filter.

Folders are opened in a new Nautilus window. Files are handed to the desktop's
default application through `xdg-open`. The popup closes once a destination is
opened.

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

Run the behavioral QML regressions (requires Qt Quick Test and `qmltestrunner`):

```bash
cd "$PLUGIN_DIR"
bash tests/run.sh
```

The suite runs the real browser and asynchronous directory models offscreen,
using a small replacement for the Omarchy host surface. Validate the installed
panel visually as well, since the host's screen geometry is covered on desktop.

See [`SPEC.md`](SPEC.md) for the interaction contract and implementation notes.

### Validation status — 4 December 2026

- All three shell/QML commands above exited with code 0 for version 0.2.1.
- `qmllint` reported zero errors, with remaining warnings about standalone
  `qs.*` import resolution, dynamic properties and component context. These
  warnings were not suppressed; exit code 0 does not mean warning-free output.
- The behavioral QML suite passed. Desktop checks covered the top, left and
  right bars, deep navigation, screen overflow and a compact filtered result.
- The [Marketplace static checker](https://plugins.omarchy.org/publish.html)
  now reports zero errors and zero warnings, with the supplied three-column
  screenshot as its root `preview.png`. This is a static result, not Marketplace
  listing approval.

### Known limitation

An additional exploratory test found that a directory containing `#` in its
name did not load. The cause remains undiagnosed; that case is not covered by
the passing regression suite.

## Remove

```bash
omarchy plugin remove omarchy-columns
```

Remove its shortcut from `~/.config/hypr/bindings.lua` if you added one.

## License

MIT. See [`LICENSE`](LICENSE).

## Origem

Criado 100% com carinho e IA.
