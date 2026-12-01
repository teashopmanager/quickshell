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
| Style | Theme, Font, Background, Bar (style, position, behavior, plugins, edit layout, saved bars), Terminal, Screensaver, Switcher, Greeter |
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

## Open at a place

```sh
qs ipc call controlmenu openAt setup.keyboard
```

The route is the entry labels in lowercase joined by dots.

## Notes

- Rows come from bindings, so lists with `keepOpen: true` update live.
- `refresh()` on a module runs every time the menu opens.
- The window is kept loaded (`keepLoaded: true`) so it opens instantly.
