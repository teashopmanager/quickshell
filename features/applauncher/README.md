# features/applauncher/

The app launcher: search installed apps and start them.

| File | What it does |
|---|---|
| `AppLauncher.qml` | The window, keys and IPC `launcher` (toggle, open, close) |
| `AppService.qml` | Lists apps from `.desktop` files (Quickshell `DesktopEntries`), ranks matches, launches |
| `components/AppItem.qml` | One row: icon, name, description |
| `scripts/apps.py` | The old backend from before `DesktopEntries`; nothing uses it now, so it can be removed |

## Keys

Type to search · ↑ ↓ select · Enter start · Ctrl+H hide/unhide the app ·
Tab shows hidden apps · Esc close.

## Change things

- Window size: `appLauncher` in `popups` (`state/appearance.json`).
- Number of results: `maxResults` in `AppService.qml`.
- Hidden apps are saved in `state/hidden-apps.json`.
- Terminal apps (like Neovim) open in kitty.
- The window is kept loaded (`keepLoaded: true`) so it opens instantly.
