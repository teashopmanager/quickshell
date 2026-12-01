# bar/

The bar: one per screen, made of plugins in groups, drawn in a style.
Every color comes from the theme, so the bar follows Style › Theme.

```
Bar.qml          one window per screen, three sections (left, center, right),
                 edit mode keys and the drag ghost
BarModules.qml   loads modules/<name>/Module.qml by name, no list to keep up to date
BarStyle.qml     the chosen style: styles/_default.jsonc + styles/<id>.jsonc + your
                 "bar" settings; module looks and Behavior
BarColors.qml    every bar color: background, groups, shades, rainbow, text contrast,
                 named("green") for theme colors by name
BarEditor.qml    edit mode, layout changes, the inspector's saving and keys,
                 Behavior switches, snapshot() for Saved bars (IPC "baredit")
BarBackdrop.qml  reads the wallpaper colors behind the bar for readable text
BarApps.qml      an app's icon and name from its id (title and workspaces variants)
components/      BarSection, BarGroup, BarModule, BarArrow, BarDropSlot,
                 BarEditOverlay      edit mode frame, click to select, drag
                 BarInspector        the card under a selected module
                 InspectorChip, InspectorToggle   its buttons and switches
                 BarPopout, PopoutRow             hover cards
                 BarSlider, BarIconButton         hover slide-outs
                 displays/           Bar, Ring, Dots, Steps, Graph (a module's value)
modules/<name>/  one folder per plugin (Module.qml), drawn variants in variants/
styles/*.jsonc   one file per style
scripts/         wallpaper_strip.py (Pillow), list_modules.sh
```

## Plugins (`modules/`)

| Plugin | Hover card | Slide-out | Pulse |
|---|---|---|---|
| battery | status, time left, power, health | | below 15 % |
| bluetooth | adapter, connected devices (battery) | | |
| brightness | | slider | |
| clock | month calendar with week numbers | the date | |
| disk | mount, free, used | | |
| media | cover, song, album, progress | previous / next | |
| mic | | slider | |
| network | connection, network, signal, IP | | |
| recording | | | while recording |
| temp | temperature, warm / hot limits | | |
| updates | count, what the clicks do | | |
| uptime | up since, uptime | | |
| usage | CPU, memory | | |
| volume | | slider | |
| weather | place, now, temperature | | |
| workspaces | | | |
| clipboard | kind and more of the text | | |
| colorpicker | last color in hex and rgb | | |
| displays | each screen's size and scale | | |
| failed | the failed services | | while something failed |
| git | branch, not committed, ahead / behind | | |
| gpu | driver, MHz now and max | | |
| notifications | count, Do Not Disturb, the latest | | after a new one |
| ping | host, last, average, lost | | |
| power | status, watts | | |
| scratchpad | every special workspace and its windows | | |
| sun | sunrise, sunset, daylight, moon | | |
| theme | the theme's colors | | |
| timer | time left, when it ends | | when done |
| vpn | name, type, device, IP | | |
| wallpaper | a thumbnail | | |
| worldclock | every city and the difference | | |

Without extras: caffeine, capslock, date, dnd, language, launcher,
netspeed, nightlight, powerprofile, privacy, submap, title, tray.

Some plugins only show when there is something to show: failed (a
service failed), scratchpad (a special workspace has windows), vpn (a
tunnel is up), gpu / power (a card / battery was found).

**Clicks on the newer plugins:** theme (click: Style › Theme, scroll:
next theme), wallpaper (click / scroll: next, right: Style › Background),
notifications (click: Notification Center, right: Do Not Disturb),
clipboard (click: clipboard window, right: empty it), colorpicker (click:
pick with hyprpicker, right: copy the last again), scratchpad (click:
show / hide), git (click: your Git window on the repo, right: check now),
timer (click: start / pause, right: reset, scroll: ±5 min), worldclock
(click: next city, right: World clocks settings), vpn (click: disconnect), failed (click: details in
kitty), displays (click: Setup › Display), ping (click: ping now).

**Settings for single plugins:** Control Menu › Style › Bar › Plugin
settings (world clocks, timer, ping, git repo, power, sun location). Get
there faster with a right click on the world clock, or the Settings button
(key `S`) in edit mode's inspector. They are saved in the "bar" group of
`state/appearance.json`, and the defaults are in `BarStyle.qml` (PLUGIN
SETTINGS):

| Key | Plugin | Default |
|---|---|---|
| `clipboardCommand` | clipboard | `["qs", "ipc", "call", "clipboard", "toggle"]` |
| `gitWorkTree`, `gitDir` | git | `~/.config/quickshell`, `~/.shell-git` (your qsgit; `""` = a normal repo). The menu lists the repos from your Git window's `state/git.json` |
| `timerMinutes` | timer | `25` |
| `worldClocks` | worldclock | `[["NYC", "America/New_York"], ["LON", "Europe/London"], ["TYO", "Asia/Tokyo"]]` |
| `sunLat`, `sunLon` | sun | your own place wins, else the weather location, else Stockholm |
| `powerMax` | power | `30` (watts that fill a bar or ring) |
| `pingHost` | ping | `"1.1.1.1"` |
Middle click on volume mutes the microphone; scroll on workspaces switches.

**Add one:** copy `modules/clock/` to `modules/<name>/` and edit `Module.qml`.
It starts from `BarModule { icon; label; tint; onClicked: ... }`. Its
**first comment line** is the description shown in Style › Bar › Plugins
and in the inspector. It shows up without any list to edit.

- `value`: 0-1 (battery 64 % = 0.64) gives the module every display.
- `variants` (+ `variantLabels`, `customSource`): its own variants.
- `iconSource`: an image instead of the glyph (an app icon, a cover).
- `tint`: the module's own theme color name (`"green"`), used by every look
  except `plain`. A status color (muted = red) goes in `iconColor`; use
  `tintColor` for the normal color.
- Optional extras, each gets its own switch in the inspector:

```qml
expand: Component { BarSlider { value: 0.5; onMoved: v => ... } }   // slides out on hover
popout: Component { PopoutRow { name: "IP"; value: "10.0.0.2" } }   // card on hover
pulse: percent < 15                                                 // icon fades in and out
pulseLabel: "Pulse when low"                                        // the pulse's switch
```

## Displays and variants

**Display** (edit mode › Display, key `D`): how a module's value is
drawn. Every module with a `value` (0-1) gets all of them: battery,
brightness, disk, gpu, mic, network (Wi-Fi signal), ping, power, temp,
timer (time left), usage, volume.

| Display | Shows |
|---|---|
| Text | icon and value (as before) |
| Bar | icon and a small gauge |
| Bar + text | icon, gauge and value |
| Ring | a ring that fills (instead of the icon) and the value |
| Dots | icon and five dots |
| Steps | icon and five rising bars |
| Graph | icon, the last 10 values as bars, and the value |

**Variant** (edit mode › Variant, key `V`): a module's own ways to show
itself. The first one is the default.

| Plugin | Variants |
|---|---|
| clock | Digital, Stacked, Words ("sju över åtta"), Analog, Binary, Date + time |
| media | Text, Cover, Progress, Equalizer, Icon only |
| network | Name, Signal, Speed (↓ ↑), IP |
| title | Text, App + text, App name, Class |
| workspaces | Numbers, Apps (app icons), Count (windows per workspace) |
| theme | Name, Icon only, Swatches (the theme's colors) |
| wallpaper | Name, Thumbnail, Icon only |
| notifications | Count, Dot, Icon only |
| clipboard | Preview, Kind |
| colorpicker | Dot, Hex |
| scratchpad | Count, Apps |
| git | Branch, Marks (● ↑ ↓), Dot |
| timer | Countdown (18:42), Minutes (19m) |
| worldclock | City + time, Time only |
| sun | Next (sunrise / sunset), Moon |
| gpu | Percent, MHz |
| displays | Count, External (hidden with one screen) |

Saved per module: `"modules": { "battery": { "display": "ring" }, "clock": { "variant": "analog" } }`.

**Add a display:** a file in `components/displays/` with `value` (0-1),
`color` and optionally `history`; add its name to `moduleDisplays`,
`displayLabels` and `displayFiles` in `BarStyle.qml`. Every module with a
value gets it.

**Give a plugin settings:** add the value in `BarStyle.qml` (PLUGIN
SETTINGS), read it in the plugin, add a row in
`features/controlmenu/modules/plugins/PluginSettings.qml`, and set
`settingsRoute` on the plugin so the inspector gets a Settings button.

**Add a variant:** add its name to the module's `variants`; change
`label` / `icon` for it, or point `customSource` at a file in the
module's `variants/` folder (it gets `module` set to the module).

**Give a module a value:** `value: percent / 100` (-1 = none right now).

## Styles (`styles/`)

`.jsonc` files with full-line `//` comments. A style only holds what
differs from `_default.jsonc`, which documents every key (height,
background, opacity, groups, colors, round, padding, look, workspace and
clock looks, ...). Colors are theme names (`"colors": ["blue", "green"]`),
never hex, so every style follows the theme. Chips is the newest: round
islands, icons on chips, the ring workspaces.

**Add one:** copy a file, change what you want. It appears in Style › Bar ›
Bar style.

## Module looks

How a module is drawn: `plain`, `colored`, `chip`, `square`, `filled`,
`pill`, `solid`, `outline`, `underline`, `split`, `edge`, `dot`. A style sets
one for every module with `"look"`; edit mode changes single modules.
Workspaces has its own: `box`, `fill`, `text`, `underline`, `dot`,
`bracket`, `pill` and `ring` (pill and ring slide to the active one).
The clock shows a clock icon in every look except `plain`.

**Add a look:** add its name to `moduleLooks` (and `lookLabels`) in
`BarStyle.qml`, then draw it in `components/BarModule.qml` (search "LOOKS").
It shows up in the inspector by itself.

## Edit mode

Start: Style › Bar › Edit layout, or `qs ipc call baredit toggle`.

- **Drag** a module onto another (green line) or an empty slot (new group).
  A drag starts when the mouse moves, so a plain click selects.
- **Right-click** removes a module.
- **Click** selects it and opens the **inspector** under it: look,
  variant, display, color, icon/text, and the module's own switches (hover card, slide-out, hover
  highlight, pulse; only the ones it has). "Reset" makes it follow the
  style again, "This look on all" gives every module its look.

| Key | Does |
|---|---|
| `Tab` / `Shift+Tab` | next / previous module |
| `1`-`9` | look number n |
| `C` / `Shift+C` | next / previous color |
| `I` | icon and text, icon only, text only |
| `V` / `Shift+V` | next / previous variant |
| `D` / `Shift+D` | next / previous display |
| `S` | the module's settings in the Control Menu (leaves edit mode) |
| `H` `E` `L` `P` | hover card, slide-out, hover highlight, pulse on/off |
| `A` | this look on every module |
| `Backspace` | reset the module |
| `Esc` | close the inspector, again: leave edit mode |

The keys work both in the bar and in the inspector (Hyprland gives the
keyboard to the inspector's popup, so it passes them on).

Saved at once in `state/appearance.json`:

```json
"bar": {
  "look": "chip",
  "modules": {
    "media": { "look": "pill", "color": "green", "show": "icon" },
    "clock": { "popout": false },
    "battery": { "pulse": false, "hover": false }
  }
}
```

## Behavior

Control Menu › Style › Bar › Behavior, or
`qs ipc call baredit toggleSetting animations | popouts | expands | hoverHighlight`.

```json
"bar": { "animations": true, "popouts": true, "expands": true, "hoverHighlight": true, "popoutDelay": 350 }
```

- `animations: false`: everything is instant, no pulse, long labels are
  cut with "…" instead of scrolling.
- `popouts` / `expands` / `hoverHighlight: false`: no hover cards / no
  slide-outs / no background under the mouse, on any module.
- `popoutDelay`: ms over a module before its card opens (Fast 150,
  Normal 350, Slow 800).

Off here always wins over a module's own switch in the inspector.

## Layout and settings

The "bar" group in `state/appearance.json` wins over the style: `style`,
`position`, `compact`, `height`, `width`, `opacity`, `layout`, `look`,
`modules` and the Behavior keys above. The layout is sides › groups ›
plugin names:

```json
{ "left": [["workspaces"]], "center": [["title"]], "right": [["volume", "network"], ["clock"]] }
```

**Saved bars** (Style › Bar › Saved bars) store `BarEditor.snapshot()`:
the bar exactly as it is, including the layout and look that come from
the style file, every module's settings and Behavior. Using a saved bar
gives the same bar even after the style file changed. Bars saved before
this only hold your own settings; save them again to make them complete.

## Notes

- Never hide a group with `visible`: a hidden parent hides its children for
  good. Groups use `hasContent` instead.
- Text color is picked for contrast against the group, the bar and the
  wallpaper behind it. Don't hardcode text colors in a plugin.
- A plugin that needs its screen declares `property ShellScreen screen`.
- The bar reads `BarStyle.layoutLeft`, `layoutCenter` and `layoutRight`,
  which are only replaced when that side's modules change. Saving a look,
  a color or a switch therefore never rebuilds the modules. Don't bind the
  sections to a layout object that is rebuilt on every settings change.
