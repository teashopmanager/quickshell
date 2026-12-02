# bar/

The bar: one per screen, made of plugins in groups, drawn in a style.
Every color comes from the theme, so the bar follows Style › Theme.

```
Bar.qml          one window per screen, three sections (left, center, right),
                 edit mode keys and the drag ghost
BarModules.qml   loads modules/<name>/Module.qml by name, no list to keep up to date
BarStyle.qml     the chosen style: styles/_default.jsonc + styles/<id>.jsonc + your
                 settings in state/bar.json; looks, displays, Behavior, plugin settings
BarColors.qml    every bar color: background, groups, shades, rainbow, text contrast,
                 named("green") for theme colors by name
BarEditor.qml    edit mode, layout changes, the inspector's saving and keys,
                 Behavior switches, snapshot() for Saved bars (IPC "baredit")
BarBackdrop.qml  reads the wallpaper colors behind the bar for readable text
BarApps.qml      an app's icon and name from its id (title, workspaces, scratchpad)
BarProject.qml   the git repo of the focused window (project, github, todos, worktime)
BarFocus.qml     a focus session: Do Not Disturb, countdown, optional saved bar
components/      BarSection, BarGroup, BarModule, BarArrow, BarDropSlot,
                 BarEditOverlay      edit mode frame, click to select, drag
                 BarInspector        the card under a selected module
                 BarAddButton, BarAddPicker       edit mode's + and Add plugin list
                 InspectorChip, InspectorToggle   its buttons and switches
                 BarPopout, PopoutRow             hover cards
                 BarSlider, BarIconButton         hover slide-outs
                 displays/           Bar, Ring, Dots, Steps, Graph (a module's value)
modules/<name>/  one folder per plugin (Module.qml), drawn variants in variants/
styles/*.jsonc   one file per style
scripts/         wallpaper_strip.py (Pillow), list_modules.sh (name, description,
                 category of every plugin), focused_project.sh (BarProject)
```

## Settings: `state/bar.json`

Everything you change is saved in `state/bar.json` (the "bar" group of
Appearance) and wins over the style. The Control Menu and edit mode write
it; you never need to edit it by hand, but you can (it applies live).

| Key | What | Set in |
|---|---|---|
| `style`, `position`, `compact` | the style, the screen edge, icons only | Style › Bar |
| `height`, `width`, `opacity` | the bar's size and how solid it is | by hand |
| `layout` | sides › groups › plugin names | edit mode (drag) |
| `look` | the look of every module | edit mode › This look on all |
| `modules` | each module's own look, color, show, display, variant and switches | edit mode's inspector |
| `animations`, `popouts`, `expands`, `hoverHighlight`, `popoutDelay` | Behavior | Style › Bar › Behavior |
| `worldClocks`, `timerMinutes`, `pingHost`, `gitWorkTree`, `gitDir`, `powerMax`, `sunLat`, `sunLon`, `portsHidden`, `devServices`, `focusMinutes`, `focusBar`, `lastCommandNotify` | plugin settings | Style › Bar › Plugin settings |
| `clock24`, `clockSeconds` | the clock | Setup › Date & Time |
| `clipboardCommand`, `mediaWidth`, `title*`, `weatherFahrenheit` | single plugins | by hand (see each Module.qml) |

The layout:

```json
{ "left": [["workspaces"]], "center": [["title"]], "right": [["volume", "network"], ["clock"]] }
```

**Saved bars** (Style › Bar › Saved bars, `state/bar-presets.json`) store
`BarEditor.snapshot()`: the bar exactly as it is, including the layout and
look that come from the style file, every module's settings, Behavior and
plugin settings. Using a saved bar gives the same bar even after a style
file changed. Delete asks "Are you sure you want to delete the bar
"<name>"?" first (Enter / Y yes, Esc / N no). Bars saved before this only hold your own settings; save
them again to make them complete.

## Plugins (`modules/`)

55 plugins. The ones with extras:

| Plugin | Hover card | Slide-out | Pulse |
|---|---|---|---|
| battery | status, time left, power, health | | below 15 % |
| bluetooth | adapter, connected devices (battery) | | |
| brightness | | slider | |
| clipboard | kind and more of the text | | |
| clock | month calendar with week numbers | the date | |
| colorpicker | last color in hex and rgb | | |
| disk | mount, free, used | | |
| displays | each screen's size and scale | | |
| failed | the failed services | | while something failed |
| focus | time left, when it ends, length and bar | | |
| git | branch, not committed, ahead / behind | | |
| github | the latest CI run, each open PR | | when CI failed |
| gpu | driver, MHz now and max | | |
| lastcommand | command, folder, exit code, time | | when it failed |
| media | cover, song, album, progress | previous / next | |
| mic | | slider | |
| network | connection, network, signal, IP | | |
| notifications | count, Do Not Disturb, the latest | | after a new one |
| ollama | each loaded model, size, when it unloads | | |
| ping | host, last, average, lost | | |
| ports | each listening port (click a row) | | |
| power | status, watts | | |
| project | repo folder, branch, changes, ahead / behind | | |
| recording | | | while recording |
| scratchpad | every special workspace and its windows | | |
| services | each service, start / stop button | | |
| ssh | each host and how long it has been open | | |
| sun | sunrise, sunset, daylight, moon | | |
| temp | temperature, warm / hot limits | | |
| theme | the theme's colors | | |
| timer | time left, when it ends | | when done |
| todos | the first TODO / FIXME (click a row) | | |
| updates | count, what the clicks do | | |
| uptime | up since, uptime | | |
| usage | CPU, memory | | |
| volume | | slider | |
| vpn | name, type, device, IP | | |
| wallpaper | a thumbnail | | |
| weather | place, now, temperature | | |
| workspaces | | | |
| worldclock | every city and the difference | World clocks settings | | |
| worktime | today per project, the last 7 days | | |

Without extras: caffeine, capslock, date, dnd, language, launcher,
netspeed, nightlight, powerprofile, privacy, submap, title, tray.

Some only show when there is something to show: failed (a service
failed), scratchpad (a special workspace has windows), vpn (a tunnel is
up), gpu / power / brightness (a card / battery / backlight was found),
and most developer plugins (see below).

**Clicks on the newer plugins:**

| Plugin | Left | Right | Scroll / other |
|---|---|---|---|
| theme | Style › Theme | | next / previous theme |
| wallpaper | next wallpaper | Style › Background | next / previous |
| notifications | Notification Center | Do Not Disturb | |
| clipboard | your clipboard window | empty the clipboard | |
| colorpicker | pick with hyprpicker | copy the last color again | |
| scratchpad | show / hide it | | next special workspace |
| git | your Git window on the repo | check now | |
| timer | start / pause | reset | ±5 min |
| worldclock | next city | World clocks settings | |
| vpn | disconnect | | |
| failed | details in kitty | check now | |
| displays | Setup › Display | | |
| ping | ping now | | |
| volume | mute | Setup › Audio | middle: mute the microphone |
| workspaces | switch | | next / previous |
| lastcommand | hide it | terminal in its folder | |
| ports | open the first web port | | rows open their port, right click a row hides it |
| services | start / stop the first | Services settings | buttons per service |
| ollama | unload the models | | |
| project | your Git window on the repo | terminal in the repo | |
| github | PRs in the browser | latest run in the browser | |
| todos | open the first in Neovim | | rows open theirs |
| worktime | | open `state/worktime.json` | |
| focus | start / stop | Focus settings | |

**Plugin settings:** Control Menu › Style › Bar › Plugin settings has
world clocks (add a city, show first, move, rename, remove), timer,
ping, git repo, power, sun location, ports, services, focus and last command. Get there faster with a right
click on the world clock, or Settings (key `S`) in edit mode's
inspector. The defaults are in `BarStyle.qml` (PLUGIN SETTINGS): timer
25 min, ping 1.1.1.1, git = your qsgit (`~/.shell-git` for
`~/.config/quickshell`), power 30 W, sun = the weather location (else
Stockholm), cities NYC, LON, TYO, hidden port 9222, services postgresql, focus 25 min
with your own bar, last command notifies after 10 s.

## Developer plugins

In the **Development** category of the Add plugin list (with git).
All of them are cheap: they check every 10 s to 3 min, and the ones that
follow your project share one check (`BarProject.qml`).

| Plugin | Shows | Needs |
|---|---|---|
| lastcommand | the last long command (3 s or more; short ones don't hide it): ⟳ running, ✓ / ✗ and how long; notifies when a long one finishes | the zsh hook below |
| ports | listening local servers (`:5173 :5432`); hidden when none. System ports (DNS, LLMNR 5355, CUPS, mDNS) never show; 9222 (Brave's DevTools) is hidden by default, change it in Plugin settings › Ports | `ss` (iproute2) |
| services | your dev services running ●, stopped ○ | the sudoers rule below to start / stop |
| ssh | open SSH connections; hidden when none | |
| ollama | the loaded model and its memory; hidden when Ollama isn't running | `ollama` |
| project | the repo of the focused window: `iv1351 · main ●↑1` | `git` |
| github | latest CI ✓ / ✗ / ⟳ and open PRs for that repo | `github-cli`, `gh auth login` |
| todos | TODO / FIXME count in that repo | `ripgrep` |
| worktime | minutes per project today (`state/worktime.json`, 14 days); terminals, Neovim and VS Code | |
| focus | a focus session: Do Not Disturb, countdown, optional saved bar | |

**The project** is found from the focused window: kitty → zsh → nvim, the
deepest process's folder, then its git repo. VS Code (and code-oss,
VSCodium) keeps its folder inside, so there it comes from VS Code's
`globalStorage/storage.json`, matched against the window title. Repos with their history in
their own folder (your qsgit) come from `state/git.json` ("separate"),
else `~/.config/quickshell` + `~/.shell-git` and `~/.config/nvim` +
`~/.nvim-git`. It keeps the last repo while you are in the browser.

**worktime** adds one minute per minute while the focused window is
inside a repo and you have touched the keyboard or mouse in the last 5
minutes; the browser never counts. Each day is its own entry in
`state/worktime.json`, so "today" starts at 0 at midnight; days older
than 14 are removed. To reset by hand, stop Quickshell first (it keeps
the minutes in memory and writes the whole file every minute):

```sh
qs kill
rm ~/.config/quickshell/state/worktime.json   # or edit one day / project
qs -d
```

**lastcommand** needs one line in `~/.zshrc`:

```zsh
source ~/.config/quickshell/bar/modules/lastcommand/lastcommand.zsh
```

It writes the command to `$XDG_RUNTIME_DIR/qs-lastcommand` before and
after it runs; nothing else. Open terminals need `source ~/.zshrc` once.
Only commands of 3 s or more show (`QS_LASTCOMMAND_MIN` in the shell
changes it); a shorter one puts the earlier line back when it ends, so
`ls` after a build keeps the build in the bar. A finished command stays
10 minutes, then only the icon is left. Interactive programs (nvim, ssh,
htop) count as long commands too. The file is gone after a reboot; the
plugin finds it again once the hook writes it. Only zsh is supported,
and with several terminals the last command to start or end wins.

**services** shows the services in Plugin settings › Services (add,
remove). Starting and stopping uses `sudo -n systemctl start|stop`, so
it needs a sudoers rule for exactly those services. Plugin settings ›
Services › Copy sudoers command copies it; paste it in a terminal (run
it again after adding a service):

```sh
echo "$USER ALL=(root) NOPASSWD: /usr/bin/systemctl start postgresql.service, /usr/bin/systemctl stop postgresql.service" | sudo tee /etc/sudoers.d/50-services && sudo chmod 440 /etc/sudoers.d/50-services && sudo visudo -c
```

**focus** turns on Do Not Disturb and, if you picked one in Plugin
settings › Focus, switches to a saved bar. When the time is up (or you
click again) Do Not Disturb and your bar go back, and you get a
notification. Restarting Quickshell during a session leaves them as they
are.

## Module looks

How a module is drawn: `plain`, `colored`, `chip`, `square`, `filled`,
`pill`, `solid`, `outline`, `underline`, `split`, `edge`, `dot`. A style sets
one for every module with `"look"`; edit mode changes single modules.
Workspaces has its own: `box`, `fill`, `text`, `underline`, `dot`,
`bracket`, `pill` and `ring` (pill and ring slide to the active one).
The clock shows a clock icon in every look except `plain`.

## Displays and variants

**Display** (edit mode › Display, key `D`): how a module's value is
drawn. Every plugin with a `value` (0-1) gets all of them: battery,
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

**Variant** (edit mode › Variant, key `V`): a plugin's own ways to show
itself. The first one is the default.

| Plugin | Variants |
|---|---|
| clipboard | Preview, Kind |
| clock | Digital, Stacked, Words ("sju över åtta"), Analog, Binary, Date + time |
| colorpicker | Dot, Hex |
| displays | Count, External (hidden with one screen) |
| git | Branch, Marks (● ↑ ↓), Dot |
| gpu | Percent, MHz |
| media | Text, Cover, Progress, Equalizer, Icon only |
| network | Name, Signal, Speed (↓ ↑), IP |
| notifications | Count, Dot, Icon only |
| scratchpad | Count, Apps |
| sun | Next (sunrise / sunset), Moon |
| theme | Name, Icon only, Swatches (the theme's colors) |
| timer | Countdown (18:42), Minutes (19m) |
| title | Text, App + text, App name, Class |
| wallpaper | Name, Thumbnail, Icon only |
| workspaces | Numbers, Apps (app icons), Count (windows per workspace) |
| worldclock | City + time, Time only |

## Edit mode

Start: Style › Bar › Edit layout, or `qs ipc call baredit toggle`.

- **Add** a plugin with the **+** at the inner edge of each side (end of
  the left, both ends of the center, start of the right), or key `N` to
  add one right after the selected module. The list shows the plugins
  not on the bar, grouped by category; about six rows show, scroll or
  type to search. `Enter` adds it to the group next to the +, `Shift+Enter`
  as a new group of its own. The new module is selected, so the
  inspector opens on it.
- **Drag** a module onto another (green line) or an empty slot (new group).
  A drag starts when the mouse moves, so a plain click selects.
- **Right-click** removes a module.
- **Click** selects it and opens the **inspector** under it: look,
  variant, display, color, icon/text, and the module's own switches
  (hover card, slide-out, hover highlight, pulse; only the ones it has).
  "Settings" opens its plugin settings, "Reset" makes it follow the style
  again, "This look on all" gives every module its look.

| Key | Does |
|---|---|
| `Tab` / `Shift+Tab` | next / previous module |
| `N` | add a plugin after the selected module (the Add plugin list) |
| `1`-`9` | look number n |
| `V` / `Shift+V` | next / previous variant |
| `D` / `Shift+D` | next / previous display |
| `C` / `Shift+C` | next / previous color |
| `I` | icon and text, icon only, text only |
| `H` `E` `L` `P` | hover card, slide-out, hover highlight, pulse on/off |
| `S` | the module's settings in the Control Menu (leaves edit mode) |
| `A` | this look on every module |
| `Backspace` | reset the module |
| `Esc` | close the inspector, again: leave edit mode |

In the Add plugin list: type to search, `↑` `↓` (or `Tab`) to choose,
`Enter` to add, `Shift+Enter` to add as a new group, `Esc` to close it.

The keys work both in the bar and in the inspector (Hyprland gives the
keyboard to the inspector's popup, so it passes them on).

Saved at once in `state/bar.json`:

```json
{
  "look": "chip",
  "modules": {
    "media": { "look": "pill", "color": "green", "show": "icon", "variant": "cover" },
    "battery": { "display": "ring", "pulse": false },
    "clock": { "variant": "analog", "popout": false }
  }
}
```

## Behavior

Control Menu › Style › Bar › Behavior, or
`qs ipc call baredit toggleSetting animations | popouts | expands | hoverHighlight`.

- `animations: false`: everything is instant, no pulse, long labels are
  cut with "…" instead of scrolling.
- `popouts` / `expands` / `hoverHighlight: false`: no hover cards / no
  slide-outs / no background under the mouse, on any module.
- `popoutDelay`: ms over a module before its card opens (Fast 150,
  Normal 350, Slow 800).

Off here always wins over a module's own switch in the inspector.

## Styles (`styles/`)

`.jsonc` files with full-line `//` comments. A style only holds what
differs from `_default.jsonc`, which documents every key (height,
background, opacity, groups, colors, round, padding, look, workspace and
clock looks, ...). Colors are theme names (`"colors": ["blue", "green"]`),
never hex, so every style follows the theme. Chips: round islands, icons
on chips, the ring workspaces.

## Adding things

| To add | Do this |
|---|---|
| A plugin | copy `modules/clock/` to `modules/<name>/`, edit `Module.qml`. Its first comment sentence is its description in Style › Bar › Plugins, the inspector and the Add plugin list. A `Category: System` line in the header groups it in the Add plugin list (Desktop, Time and weather, Sound and media, Network, Development, System; none = Other; order in `BarEditor.categoryOrder`). No list to edit |
| A style | copy a file in `styles/`, change what you want; it appears in Style › Bar › Bar style |
| A look | its name in `moduleLooks` (and `lookLabels`) in `BarStyle.qml`, then draw it in `components/BarModule.qml` (search "LOOKS"); it shows up in the inspector |
| A display | a file in `components/displays/` with `value` (0-1), `color` and optionally `history`; its name in `moduleDisplays`, `displayLabels` and `displayFiles` in `BarStyle.qml` |
| A variant | its name in the plugin's `variants`; change `label` / `icon` for it, or point `customSource` at a file in the plugin's `variants/` folder (it gets `module` set) |
| A plugin setting | its default in `BarStyle.qml` (PLUGIN SETTINGS), read it in the plugin, a row in `features/controlmenu/modules/plugins/PluginSettings.qml`, and `settingsRoute` on the plugin |

What a plugin (`BarModule { ... }`) can set:

```qml
tint: "green"                                                       // its color in colored looks
value: percent / 100                                                // 0-1: every display (-1 = none)
variants: ["text", "analog"]                                        // its own variants
iconSource: "file:///..."                                           // an image instead of the glyph
expand: Component { BarSlider { value: 0.5; onMoved: v => ... } }   // slides out on hover
popout: Component { PopoutRow { name: "IP"; value: "10.0.0.2" } }   // card on hover
pulse: percent < 15                                                 // icon fades in and out
pulseLabel: "Pulse when low"                                        // the pulse's switch
settingsRoute: "style.bar.plugin-settings.timer"                    // Settings in the inspector
```

A status color (muted = red) goes in `iconColor`; use `tintColor` for
the normal color.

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
