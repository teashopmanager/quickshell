# bar/

The bar: one per screen, made of plugins in groups, drawn in a style.

```
Bar.qml          one window per screen, three sections (left, center, right), edit mode
BarModules.qml   loads modules/<name>/Module.qml by name, no list to keep up to date
BarStyle.qml     the chosen style: styles/_default.jsonc + styles/<id>.jsonc + your overrides
BarColors.qml    every bar color: background, groups, shades, rainbow, text contrast
BarEditor.qml    edit mode and every layout change (IPC "baredit")
BarBackdrop.qml  reads the wallpaper colors behind the bar for readable text
components/      BarSection, BarGroup, BarModule, BarArrow, BarDropSlot, BarEditOverlay,
                 BarInspector + InspectorChip (edit mode), BarPopout + PopoutRow
                 (hover cards), BarSlider + BarIconButton (expand areas)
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
Give it a `tint` (a theme color name like `"green"`) for the colored looks.
Optional extras on any `BarModule`:

```qml
expand: Component { BarSlider { value: 0.5; onMoved: v => ... } }   // slides out on hover
popout: Component { PopoutRow { name: "IP"; value: "10.0.0.2" } }   // card on hover
pulse: percent < 15                                                 // icon fades in and out
```
It starts from `BarModule { icon; label; onClicked: ... }`. Its **first
comment line** is the description shown in Style › Bar › Plugins. It shows
up there without any list to edit.

## Styles (`styles/`)

`.jsonc` files with full-line `//` comments. Every style follows the theme
(colors are theme names: `"colors": ["blue", "green"]`). A style only holds what differs
from `_default.jsonc`, which documents every key (height, background,
opacity, groups, colors, round, padding, workspace and clock looks, ...).

**Add one:** copy a file, change what you want. It appears in Style › Bar.

## Module looks

How each module is drawn: `plain`, `colored`, `chip`, `square`, `filled`,
`pill`, `solid`, `outline`, `underline`, `split`, `edge`, `dot`. A style sets
one for every module with `"look"`; edit mode changes single modules.
Workspaces has its own: `box`, `fill`, `text`, `underline`, `dot`,
`bracket`, `pill` and `ring` (pill and ring slide to the active one).

Every color is a theme color name, so everything follows Style › Theme.

**Edit mode inspector:** click a module in edit mode. Change its look,
color and icon/text; "Reset" makes it follow the style again.
Keys: `Tab` next module, `1-9` look, `C` color, `I` icon/text, `H` hover
card, `E` slide-out, `P` pulse, `A` this look on every module,
`Backspace` reset, `Esc` close (twice: leave).
Saved in `state/appearance.json`:

```json
"bar": { "look": "chip", "modules": { "media": { "look": "pill", "color": "green", "show": "icon" } } }
```

**Add a look:** add its name to `moduleLooks` (and `lookLabels`) in
`BarStyle.qml`, then draw it in `components/BarModule.qml` (search "LOOKS").
It shows up in the inspector by itself.

## Behavior

Control Menu › Style › Bar › Behavior (or `qs ipc call baredit toggleSetting
animations | popouts | expands`). Saved in the "bar" group, so Saved bars
keep them:

```json
"bar": { "animations": true, "popouts": true, "expands": true, "popoutDelay": 350 }
```

`animations: false` makes everything instant (and long labels are cut
with "…" instead of scrolling). A single module's card, slide-out or pulse
is switched in the inspector (keys `H`, `E`, `P`); off in Behavior wins.

**Saved bars** (Style › Bar › Saved bars) store `BarEditor.snapshot()`:
the bar exactly as it is, including what comes from the style file.

**Performance:** the layout is only replaced per side when its modules
change, so saving a look, a color or a switch never rebuilds the bar.

## Layout and settings

The "bar" group in `state/appearance.json` wins over the style: `style`, `position`, `compact`,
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
