# features/controlmenu/

The Control Menu: one searchable, keyboard-driven menu for settings, tools
and the system.

```
ControlMenu.qml          the window: search, breadcrumb, list, keys
ControlMenuService.qml   the menu tree, search and IPC "controlmenu"
components/MenuItem.qml  one row: icon or image, label, description, switch, ✓, hint
modules/                 one file per root entry, with its own folder for windows and scripts
```

## The menu

| Entry | Contains |
|---|---|
| Apps | Installed apps |
| Learn | Keybindings, wiki search (Hyprland, Arch, Neovim, Quickshell) |
| Trigger | Capture, Toggle, Notifications, Emoji, Translate, Text from screen, QR code, Transcode, System monitor, Projects, Kill window, Speedtest |
| Style | Theme, Font, Background, Bar (style, position, behavior, plugin settings, plugins, edit layout, saved bars), Terminal, Screensaver, Switcher, Greeter |
| Install / Remove | Packages (pacman, AUR via yay) and web apps |
| Setup | Audio, Wi-Fi, Bluetooth, keyboard, mouse, display, power, battery, date and time, default apps, location, Hyprland |
| About | System information |
| System | Lock, Suspend, Update, Clean up, Relaunch, Restart, Shutdown |

## Keys

↑ ↓ select · Enter open · → enter a submenu · ← or Backspace back (empty
search) · Esc back / close. Search finds entries in every submenu.

## Add an entry

A module (or a row in one) is an object with:

```
icon, image, label, description, keywords, tint, hint,
checked (shows a switch), current (shows ✓), keepOpen, searchable,
group (only sorts rows), and either action: () => ... or rows: [ ... ]
```

- **A row in an existing menu:** add an object to its `rows` (e.g. in `modules/Trigger.qml`).
- **A new root entry:** create `modules/MyThing.qml` (a `Scope` with the
  properties above), add an instance in `ControlMenuService.qml` and put its
  id in `modules`.
- **A window:** copy `modules/setup/TimezoneWindow.qml` (CenteredPopup +
  SearchField + list + KeyHints). Put it in the module's folder.
- **A setting that runs a command:** a script next to the module prints
  JSON for `status`; the QML builds the rows from it. Errors go to
  `notify-send`.

## Style › Bar

| Row | File | Does |
|---|---|---|
| Bar style | `modules/Style.qml` | every style in `bar/styles/`, one list (all follow the theme) |
| Position, Compact | `modules/Style.qml` | where the bar sits, icons only |
| Behavior | `modules/plugins/BarBehavior.qml` | animations, hover cards, hover sliders, hover highlight, card delay |
| Plugin settings | `modules/plugins/PluginSettings.qml` (+ `TextInputWindow.qml`) | world clocks (add a city from every time zone, rename, move, remove), timer, ping, git repo, power, sun location, ports (hide, show again), services (add, remove, copy the sudoers rule), focus (length, saved bar), last command (notify after) |
| Plugins | `modules/plugins/BarPlugins.qml` | every module on or off |
| Edit layout, Reset layout | `modules/plugins/Plugins.qml` | edit mode (`bar/BarEditor.qml`), back to the style's layout |
| Saved bars | `modules/plugins/BarPresets.qml`, `SaveBarWindow.qml` | save the bar exactly as it is (`BarEditor.snapshot()`), use or delete (Delete asks "Are you sure you want to delete the bar …?" first, `ui/ConfirmPopup.qml`) |

Saved bars are in `state/bar-presets.json` as `{ "<name>": { … } }`;
the one in use gets a ✓. Per-module looks and switches are set in edit
mode's inspector, see `bar/README.md`.

Add city uses `modules/setup/TimezoneWindow.qml` in pick mode
(`open(zone, true)` + `picked(zone)`): it only picks a zone and never
changes the system's time zone, which Setup › Date & Time still does.

Routes: `style.bar.bar-style`, `style.bar.position`, `style.bar.behavior`,
`style.bar.plugin-settings` (`.world-clocks`, `.timer`, `.ping`, `.git-repo`,
`.power`, `.sun-location`),
`style.bar.plugins`, `style.bar.edit-layout`, `style.bar.reset-layout`,
`style.bar.saved-bars`.

## Open at a place

```sh
qs ipc call controlmenu openAt setup.keyboard
```

The route is the entry labels in lowercase joined by dots.

## Notes

- Rows come from bindings, so lists with `keepOpen: true` update live.
- `refresh()` on a module runs every time the menu opens.
- The window is kept loaded (`keepLoaded: true`) so it opens instantly.
