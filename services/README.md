# services/

Shared data and system access with no window of their own. Features read
these instead of talking to the system themselves.

| File | What it does |
|---|---|
| `NotificationService.qml` | The notification daemon: receives notifications, Do Not Disturb, history |
| `WallpaperService.qml` | Lists `wallpapers/images/`, sets one with awww (transition, scaling), slideshow, IPC `wallpaper` |
| `KeybindsService.qml` | Reads Hyprland's keybinds with descriptions (`hyprctl binds -j`) |
| `EditorService.qml` | Opens files, links and folders in your editor, browser and file manager |
| `audio/` | `AudioService.qml` + `scripts/audio_backend.py`: volume, devices, apps (pactl) |
| `network/` | `NetworkService.qml` + `scripts/network_backend.py`: Wi-Fi and connections (nmcli) |
| `bluetooth/` | `BluetoothService.qml` + `scripts/bluetooth_backend.py`: devices and scanning (bluetoothctl) |
| `qmldir` | Makes them singletons |

## Use one

```qml
import "../../services" as Services

Text { text: Services.WallpaperService.current }
```

## Notes

- The Python backends print JSON for every command.
- Network and Bluetooth only poll while something shows them (`active`).
- Change the programs `EditorService` opens with `editorCommand`,
  `browserCommand` and `folderCommand`.
- The slideshow and transitions are set in Style › Background and saved in
  `state/wallpaper.json`.
