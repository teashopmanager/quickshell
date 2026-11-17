# features/

One folder per feature. Each folder owns everything it needs (windows,
services, scripts), so changing one never touches the others.

| Folder | Feature | Opened with |
|---|---|---|
| [`applauncher/`](applauncher/README.md) | App launcher with fuzzy search | `qs ipc call launcher toggle` |
| [`clipboard/`](clipboard/README.md) | Clipboard history | `qs ipc call clipboard toggle` |
| [`controlmenu/`](controlmenu/README.md) | The Control Menu (settings, tools, system) | `qs ipc call controlmenu toggle` |
| [`git/`](git/README.md) | Projects: commit, push, branches, new repos | `qs ipc call git toggle` |
| [`livewallpaper/`](livewallpaper/README.md) | Video wallpapers | Style › Background › Live |
| [`notifications/`](notifications/README.md) | Notification popups | automatic |
| [`pokemon/`](pokemon/README.md) | Who's That Pokémon game | `qs ipc call pokemon toggle` |
| [`screensaver/`](screensaver/README.md) | Screensaver designs | hypridle, Style › Screensaver |
| [`switcher/`](switcher/README.md) | Alt+Tab window switcher | Alt+Tab |
| [`sysmon/`](sysmon/README.md) | System monitor (processes, CPU, GPU, ...) | `qs ipc call sysmon processes` |

**Add a feature:** make a folder here, put its main file in it and create
it once in `shell.qml`:

```qml
import "features/myfeature" as MyFeature
...
MyFeature.MyWindow {}
```

Use `ui/CenteredPopup.qml` for a window and `appearance/` for colors and
sizes, and give it an `IpcHandler` so Hyprland can open it.
