# bar/

The bar: one per screen, made of plugins in groups, drawn in a style.

```
Bar.qml          one window per screen, three sections (left, center, right), edit mode
BarModules.qml   loads modules/<name>/Module.qml by name, no list to keep up to date
BarStyle.qml     the chosen style: styles/_default.jsonc + styles/<id>.jsonc + your overrides
BarColors.qml    every bar color: background, groups, shades, rainbow, text contrast
BarEditor.qml    edit mode and every layout change (IPC "baredit")
BarBackdrop.qml  reads the wallpaper colors behind the bar for readable text
components/      BarSection, BarGroup, BarModule, BarArrow, BarDropSlot, BarEditOverlay
modules/<name>/  one folder per plugin (Module.qml)
styles/*.jsonc   one file per style
scripts/         wallpaper_strip.py (Pillow), list_modules.sh
```

## Plugins (`modules/`)

battery, bluetooth, brightness, caffeine, capslock, clock, date, disk, dnd,
language, launcher, media, mic, netspeed, network, nightlight, powerprofile,
privacy, recording, submap, temp, title, tray, updates, uptime, usage,
volume, weather, workspaces.

**Add one:** copy `modules/clock/` to `modules/<name>/` and edit `Module.qml`.
It starts from `BarModule { icon; label; onClicked: ... }`. Its **first
comment line** is the description shown in Style › Bar › Plugins. It shows
up there without any list to edit.

## Styles (`styles/`)

`.jsonc` files with full-line `//` comments. A style only holds what differs
from `_default.jsonc`, which documents every key (height, background,
opacity, groups, colors, round, padding, workspace and clock looks, ...).
`"category"` puts it under Theme (follows the theme) or Independent (own
colors) in Style › Bar.

**Add one:** copy a file, change what you want. It appears in Style › Bar.

## Layout and settings

`state/bar.json` wins over the style: `style`, `position`, `compact`,
`height`, `opacity`, `layout`. The layout is sides › groups › plugin names:

```json
{ "left": [["workspaces"]], "center": [["title"]], "right": [["volume", "network"], ["clock"]] }
```

Edit it by dragging in **edit mode** (Style › Bar › Edit layout, or
`qs ipc call baredit toggle`): drop a plugin on another one or an empty slot,
right-click removes, Esc leaves.

## Notes

- Never hide a group with `visible`: a hidden parent hides its children for
  good. Groups use `hasContent` instead.
- Text color is picked for contrast against the group, the bar and the
  wallpaper behind it. Don't hardcode text colors in a plugin.
- A plugin that needs its screen declares `property ShellScreen screen`.
