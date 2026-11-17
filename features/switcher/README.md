# features/switcher/

Alt+Tab: hold Alt, press Tab to step through windows (most recently used
first), release Alt to switch.

| File | What it does |
|---|---|
| `Switcher.qml` | Global shortcuts, the Alt-release check, IPC `switcher` |
| `SwitcherService.qml` | Recently-used order of windows, focusing a window |
| `SwitcherWindow.qml` | Its own popup window, without open/close animation so it feels instant |
| `Styles.js`, `styles/` | IconRow, Previews (live window previews), WindowList |

## Keybinds (keybinds.lua)

It uses Hyprland global shortcuts and a `switcher` submap:

```lua
hl.bind("ALT + Tab", function() hl.dispatch(hl.dsp.global("quickshell:switcherNext")); hl.dispatch(hl.dsp.submap("switcher")) end)
```

Inside the submap: Alt+Tab / Alt+Shift+Tab, Alt+← →, Esc to cancel. See the
header of `Switcher.qml` for the whole block.

## Settings (`state/switcher.json`)

`style` (Style › Switcher) and `showDelay` (ms before the popup shows; a
quick Alt+Tab switches without showing anything).

## Note

Hyprland ignores an Alt release right after Alt+Tab, so while switching the
switcher asks Hyprland every 80 ms whether Alt is still held.
