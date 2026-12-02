# Hampus' Quickshell shell

A keyboard-driven desktop shell for **Hyprland** on **Arch Linux**, built with
[Quickshell](https://quickshell.org) (QML). One place for everything: bar,
launcher, clipboard, notifications, lock screen, greeter, window switcher,
screensaver, live wallpapers, system monitor and a Control Menu for settings.

Everything follows the active theme (32 themes in `themes/`) and updates live.

---

## Contents

- [Features](#features)
- [Requirements](#requirements)
- [Install](#install)
- [Keybinds (Hyprland)](#keybinds-hyprland)
- [Optional: root features](#optional-root-features)
- [Folder structure](#folder-structure)
- [Settings and the state folder](#settings-and-the-state-folder)
- [IPC commands](#ipc-commands)
- [Adding things](#adding-things)
- [Troubleshooting](#troubleshooting)
- [Backing up with git](#backing-up-with-git)

---

## Features

| Part | What it does |
|---|---|
| **Bar** | 55 plugins (`bar/modules/`, incl. developer plugins: last command, ports, services, ssh, ollama, project, GitHub CI, TODOs, work time, focus), 13 styles (`bar/styles/`), 12 module looks, displays (bar, ring, graph, ...) and variants per plugin, hover cards and sliders, edit mode with drag and drop, a + to add plugins and an inspector, Behavior and plugin settings in the Control Menu, saved bars, any screen edge, compact mode. Every color follows the theme |
| **Control Menu** | Apps, Learn, Trigger, Style, Install/Remove, Setup, About, System. Searchable, fully keyboard-driven |
| **Launcher** | Desktop apps with fuzzy search, hide/unhide apps |
| **Clipboard** | History with previews for images, colors, links, paths and code |
| **Notifications** | Own notification daemon, Do Not Disturb, history |
| **Lock screen and greeter** | 7 styles (`login/styles/`), shared between lock screen and greetd login |
| **Alt+Tab switcher** | 3 styles: icons, window previews, list |
| **Screensaver** | 7 designs (`features/screensaver/designs/`), e.g. an overgrown window whose sky follows the time of day |
| **Wallpapers** | Images with awww transitions and a slideshow, or **live** video wallpapers that pause while windows are open |
| **Projects** | All git repos in one window: commit, push, pull, branches, stash, diff, undo, and new GitHub repos |
| **System monitor** | Processes (grouped per app, tree view, end/kill/pause/priority) and Performance (CPU, GPU, memory, network, disk, battery, sensors). Replaces btop/nvtop |
| **Terminal** | kitty colors and zsh prompt styles that follow the theme (`terminal/`) |

## Requirements

Arch Linux with Hyprland **0.56+ (Lua config)**. Package names are for pacman
unless marked AUR. Install with `yay -S ...` to get both.

### Needed

| Package | Used for |
|---|---|
| `quickshell` | the shell itself |
| `hyprland` | compositor (0.56+, Lua config) |
| `qt6-5compat`, `qt6-svg`, `qt6-multimedia`, `qt6-multimedia-ffmpeg` | shadows, SVG icons, live wallpapers |
| `python`, `python-pillow` | backends for audio, network, bluetooth, system monitor; Pillow for image tools and bar colors |
| a **Nerd Font**, e.g. `ttf-jetbrains-mono-nerd` | every icon in the shell is a Nerd Font glyph |
| `libnotify` | `notify-send`, used for errors and messages |
| `awww` (AUR) | image wallpapers with transitions (`swww` also works) |
| `networkmanager` | Wi-Fi and network (`nmcli`) |
| `bluez`, `bluez-utils` | Bluetooth (`bluetoothctl`) |
| `pipewire`, `pipewire-pulse`, `wireplumber` | audio (`pactl`) |
| `wl-clipboard`, `cliphist` | clipboard; cliphist must be started by Hyprland (see below) |
| `kitty` | terminal used by several tools |
| `xdg-utils` | opening files, folders and links |
| `curl` | weather, web apps, link previews |

### Optional (only the feature that uses it stops working without it)

| Package | Feature |
|---|---|
| `omasnap` (AUR/Omarchy), `slurp`, `jq` | screenshots (Trigger › Capture) |
| `gpu-screen-recorder` (AUR) | screen recording |
| `hyprpicker` | color picker (Trigger and the bar's colorpicker plugin) |
| `grim`, `tesseract`, `tesseract-data-eng` (+ `-swe`) | text from screen (OCR) |
| `zbar`, `qrencode` | read and create QR codes |
| `translate-shell` | Translate |
| `wtype` | typing emojis directly |
| `hyprsunset` | night light |
| `hypridle` | idle, screensaver and suspend timers (Setup › Power writes its config) |
| `brightnessctl` | brightness module |
| `playerctl` | media controls |
| `power-profiles-daemon` | power profiles |
| `pacman-contrib`, `yay` | update count in the bar, Install/Remove |
| `fastfetch`, `pciutils` | About window, GPU name in the system monitor |
| `speedtest-cli` | network speed test |
| `github-cli` | Projects: new repos and Publish; the bar's github plugin (CI and PRs) |
| `ripgrep` | the bar's todos plugin |
| `ollama` | the bar's ollama plugin (only shown while it runs) |
| `ffmpeg` | thumbnails for live wallpapers, `scripts/compress-videos.sh` |
| `greetd` | the login screen (greeter), see `scripts/sync-greeter.sh` |
| `dolphin`, `neovim`, `brave` | file manager, editor and web apps (change in `services/EditorService.qml` and `install.sh`) |
| `zsh` | the terminal prompt styles; the bar's lastcommand plugin (one line in `~/.zshrc`, see [bar/README.md](bar/README.md#developer-plugins)) |

## Install

```sh
# 1. Packages (see Requirements; this is the needed set)
yay -S --needed quickshell qt6-5compat qt6-svg qt6-multimedia qt6-multimedia-ffmpeg \
  python python-pillow ttf-jetbrains-mono-nerd libnotify awww networkmanager \
  bluez bluez-utils pipewire pipewire-pulse wireplumber wl-clipboard cliphist kitty xdg-utils curl

# 2. The config
git clone <this repo> ~/.config/quickshell

# 3. Start it once to test (logs in the terminal)
qs
```

Then start it with Hyprland, in your autostart file:

```lua
hl.exec_once("qs -d")
hl.exec_once("awww-daemon")
hl.exec_once("wl-paste --watch cliphist store")
```

Images go in `wallpapers/images/`, live wallpapers (mp4/webm) in
`wallpapers/live/`. Both show up under Control Menu › Style › Background.

## Keybinds (Hyprland)

The shell has no keybinds of its own; Hyprland calls it over IPC. Example
for `~/.config/hypr/config/keybinds.lua`:

```lua
local function qs(target, fn) return hl.dsp.exec_cmd("qs ipc call " .. target .. " " .. fn) end

hl.bind("SUPER + Space",        qs("launcher", "toggle"),    { description = "Launcher" })
hl.bind("SUPER + A",            qs("controlmenu", "toggle"), { description = "Control Menu" })
hl.bind("SUPER + V",            qs("clipboard", "toggle"),   { description = "Clipboard" })
hl.bind("SUPER + L",            qs("lock", "lock"),          { description = "Lock" })
hl.bind("CTRL + SHIFT + Escape", qs("sysmon", "processes"),  { description = "System monitor" })
hl.bind("SUPER + ALT + W",      qs("wallpaper", "next"),     { description = "Next wallpaper" })
hl.bind("SUPER + G",            qs("git", "toggle"),         { description = "Projects" })
```

The Alt+Tab switcher uses global shortcuts (`quickshell:switcherNext`,
`switcherPrev`, `switcherCancel`, `switcherCommit`, `switcherHeld`) and a
`switcher` submap; see the header of `features/switcher/Switcher.qml`.

## Optional: root features

A few settings need root without a password prompt. Each needs one sudoers
rule (replace `<user>`). Create them like this, then check:

```sh
echo '<rule>' | sudo tee /etc/sudoers.d/NN-name
sudo chmod 440 /etc/sudoers.d/NN-name
sudo visudo -c
```

| File | Feature | Rule |
|---|---|---|
| `10-pacman` | Install/Remove without a terminal | `<user> ALL=(root) NOPASSWD: /usr/bin/pacman` |
| `20-battery-limit` | battery charge limit | see the header of `features/controlmenu/modules/setup/battery/battery.sh` |
| `30-datetime` | timezone and NTP | `<user> ALL=(root) NOPASSWD: /usr/bin/timedatectl set-timezone *, /usr/bin/timedatectl set-ntp *` |
| `40-power` | lid behavior | see the header of `features/controlmenu/modules/setup/power/power.py` |
| `50-services` | the bar's services plugin: start / stop your dev services | Style › Bar › Plugin settings › Services › Copy sudoers command (`<user> ALL=(root) NOPASSWD: /usr/bin/systemctl start postgresql.service, /usr/bin/systemctl stop postgresql.service`) |

Without the rules everything else works; those settings show an error.

## Folder structure

Every folder has its own README with what it holds and how to change it.

| Folder | What it is |
|---|---|
| [`shell.qml`](shell.qml) | entry point: creates the bar, menus, lock screen, ... |
| [`appearance/`](appearance/README.md) | colors, fonts, sizes and effects (Theme, ThemeManager, FontManager, Appearance, WindowSizes) |
| [`themes/`](themes/README.md) | one `theme.json` per color theme |
| [`ui/`](ui/README.md) | shared components: CenteredPopup, SearchField, CustomText, ... |
| [`services/`](services/README.md) | audio, network, bluetooth, notifications, wallpaper, keybinds, editor |
| [`bar/`](bar/README.md) | the bar: plugins, styles, layout, edit mode |
| [`features/`](features/README.md) | one folder per feature: |
| ↳ [`applauncher/`](features/applauncher/README.md) | app launcher |
| ↳ [`clipboard/`](features/clipboard/README.md) | clipboard history |
| ↳ [`controlmenu/`](features/controlmenu/README.md) | the Control Menu |
| ↳ [`livewallpaper/`](features/livewallpaper/README.md) | video wallpapers |
| ↳ [`notifications/`](features/notifications/README.md) | notification popups |
| ↳ [`pokemon/`](features/pokemon/README.md) | Who's That Pokémon |
| ↳ [`screensaver/`](features/screensaver/README.md) | screensaver designs |
| ↳ [`switcher/`](features/switcher/README.md) | Alt+Tab switcher |
| ↳ [`git/`](features/git/README.md) | Projects: git and GitHub |
| ↳ [`sysmon/`](features/sysmon/README.md) | system monitor |
| [`lock/`](lock/README.md) | the lock screen |
| [`login/`](login/README.md) | login styles, shared by the lock screen and the greeter |
| [`greeter/`](greeter/README.md) + [`greeter.qml`](greeter.qml) | the greetd login screen |
| [`terminal/`](terminal/README.md) | kitty colors and zsh prompt styles |
| [`scripts/`](scripts/README.md) | helper scripts (sync-greeter, ...) |
| [`state/`](state/README.md) | your settings (not in git) |
| [`wallpapers/`](wallpapers/README.md) | `images/` and `live/` (not in git) |
| [`assets/`](assets/README.md) | logos and icons |

Ground rules used everywhere:

- Every feature owns its folder; its scripts live next to it.
- Shared UI lives in `ui/`, colors and sizes come from `appearance/`. No hardcoded colors.
- Every file starts with a header: what it does, HOW TO MODIFY, NOTE.
- Popups use `ui/CenteredPopup.qml`, which only creates the window while it is
  open (`keepLoaded: true` keeps it, used by Control Menu, Launcher, Clipboard).

## Settings and the state folder

`state/*.json` holds your choices and is **not** in git. Every file is
optional: the shell uses defaults when it is missing and writes it on the
first change in the Control Menu. More in [state/README.md](state/README.md).

| File | Holds |
|---|---|
| `appearance.json` | theme, font, sizes, effects, window sizes |
| `bar.json`, `bar-presets.json` | the bar: style, position, layout, module looks, Behavior, plugin settings; saved bars |
| `wallpaper.json` | current image, transition, slideshow |
| `livewallpaper.json` | the playing live wallpaper |
| `notifications.json`, `screensaver.json`, `switcher.json`, `terminal.json`, `greeter.json` | settings of each feature |
| `weather.json` | your weather place |
| `hidden-apps.json` | apps hidden from the launcher |
| `worktime.json` | the bar's worktime plugin: minutes per project per day |
| `git.json` | where Projects looks for repos (`roots`, `separate`) |

Edits to these files apply live (the shell watches them).

## IPC commands

`qs ipc call <target> <function>`:

| Target | Functions |
|---|---|
| `controlmenu` | `toggle`, `open`, `close`, `openAt <route>` (e.g. `setup.keyboard`) |
| `launcher`, `clipboard` | `toggle`, `open`, `close` |
| `notificationcenter` | `toggle`, `open`, `close` |
| `sysmon` | `toggle`, `open`, `close`, `processes`, `performance` |
| `git` | `toggle`, `open`, `close`, `openRepo <path>` |
| `lock` | `lock`, `preview`, `isLocked` |
| `screensaver` | `start`, `stop`, `toggle`, `preview <design>`, `isActive` |
| `wallpaper` | `next` |
| `livewallpaper` | `set <file>`, `off`, `get` |
| `topbar` | `toggle`, `show`, `hide`, `isVisible` |
| `baredit` | `toggle`, `start`, `stop` (bar edit mode), `toggleSetting animations \| popouts \| expands \| hoverHighlight` |
| `pokemon`, `switcher`, `barbackdrop` | see each file |

`qs ipc show` lists everything the running shell offers.

## Adding things

| To add | Do this |
|---|---|
| A theme | copy a folder in `themes/`, edit `theme.json` |
| A bar plugin | new folder `bar/modules/<name>/Module.qml` (copy `clock`); its first comment line is its description |
| A bar style | copy a file in `bar/styles/`; only write what differs from `_default.jsonc` |
| A bar look, display, variant or plugin setting | see "Adding things" in [bar/README.md](bar/README.md) |
| A screensaver | new file in `features/screensaver/designs/`, add it to `Designs.js` |
| A lock/greeter style | new file in `login/styles/`, add it to `login/Styles.js` |
| A Control Menu entry | a row in the module under `features/controlmenu/modules/` |
| A wallpaper | drop it in `wallpapers/images/` or `wallpapers/live/` |
| A terminal style | see [terminal/README.md](terminal/README.md) |

## Troubleshooting

```sh
qs log | grep -iE "ERROR|WARN|caused"   # read error chains bottom-up
qs kill; qs -d                            # full restart (needed for new files)
```

| You see | It means |
|---|---|
| `X is not a type` | a new file wasn't picked up: restart fully. Also check that no `{` is in a comment above the imports |
| a feature does nothing | its program is missing (see Optional); errors usually come as a notification |
| `Not allowed ...` | the sudoers rule for that feature is missing |
| a crash in `~QQmlEngine` on `qs kill` | harmless Qt 6 shutdown crash |

Keep backups **outside** `~/.config/quickshell`: Quickshell reads every
file in the folder.

## Backing up with git

The config folder itself is not a git repo; git keeps its data in
`~/.shell-git` instead. Set it up once:

```sh
git init --bare ~/.shell-git
alias qsgit='git --git-dir=$HOME/.shell-git --work-tree=$HOME/.config/quickshell'
qsgit config status.showUntrackedFiles no
qsgit remote add origin git@github.com:<you>/<repo>.git
qsgit add -A && qsgit commit -m "Initial" && qsgit branch -M main && qsgit push -u origin main
```

Afterwards: `qsgit add -A && qsgit commit -m "..." && qsgit push`.

Or use the Projects window (`Super+G`, Control Menu › Trigger › System tools › Projects):
it commits, pushes and pulls this repo and every other one, see
[features/git/README.md](features/git/README.md).

On a new machine:

```sh
git clone --bare git@github.com:<you>/<repo>.git ~/.shell-git
alias qsgit='git --git-dir=$HOME/.shell-git --work-tree=$HOME/.config/quickshell'
mkdir -p ~/.config/quickshell && qsgit checkout
```
