# features/clipboard/

Clipboard history with previews.

| File | What it does |
|---|---|
| `Clipboard.qml` | The window, keys and IPC `clipboard` (toggle, open, close) |
| `ClipboardService.qml` | Reads, searches, copies and deletes entries through the script |
| `components/ClipboardEntry.qml` | One entry; recognises link, color, path, command, code, number, emoji, image and text |
| `scripts/clipboard.py` | Talks to `cliphist` and `wl-copy` |

## Needs

`cliphist` and `wl-clipboard`, and Hyprland must collect the history:

```lua
hl.exec_once("wl-paste --watch cliphist store")
```

## Keys

Type to search · Enter copy · Del delete · Ctrl+Del clear all · Esc close.

## Change things

- Window size: `clipboard` in `popups` (`state/appearance.json`).
- How an entry looks or which kinds it detects: `components/ClipboardEntry.qml`.
- The window is kept loaded (`keepLoaded: true`) so it opens instantly.
