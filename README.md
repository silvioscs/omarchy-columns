# Columns for Omarchy

A keyboard-driven column file browser for the [Omarchy](https://omarchy.org/)
bar. The bar only shows a small localized label (`Files` / `Arquivos`); the
popup starts with one column in your home directory and grows as you navigate.
On left/right bars, a compact folder icon replaces the label and follows the
bar's width, theme and transparent foreground. The popup works on every edge.

No sidebar, no breadcrumbs, no preview. Just columns, the keyboard, and the
files.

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
- Localized through Omarchy's own translation catalogs (English and Brazilian
  Portuguese included).

## Requirements

- Omarchy 4.5 or newer (Quickshell shell).
- `nautilus`, `xdg-open` and `uwsm-app` available on `PATH` (all standard on
  Omarchy).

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

The widget lands in the right section of the bar by default. Move it with:

```bash
omarchy bar move omarchy-columns --section right
```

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

Mouse: click selects, double-click opens, and the wheel scrolls through the
columns.

Folders are opened in a new Nautilus window. Files are handed to the desktop's
default application through `xdg-open`. The popup closes once a destination is
opened.

## Localization

The bar label and the small amount of popup text come from `i18n/` catalogs and
follow the language selected in Omarchy. To add a language, copy `i18n/en.json`
to the matching Omarchy language code and translate the values. Missing keys
fall back to English.

## Development

```bash
omarchy plugin validate ~/.config/omarchy/plugins/omarchy-columns
```

Run the behavioral QML regressions (requires Qt Quick Test and `qmltestrunner`):

```bash
bash tests/run.sh
```

The suite runs the real browser and asynchronous directory models offscreen,
using a small replacement for the Omarchy host surface. Validate the installed
panel visually as well, since the host's screen geometry is covered on desktop.

See [`SPEC.md`](SPEC.md) for the interaction contract and implementation notes.

## Remove

```bash
omarchy plugin remove omarchy-columns
```

Remove its shortcut from `~/.config/hypr/bindings.lua` if you added one.

## License

MIT. See [`LICENSE`](LICENSE).

## Origem

Criado 100% com carinho e IA.
