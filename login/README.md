# login/

The building blocks of the login screen and the lock screen. Both use the
same styles, so they always look the same.

```
styles/      one file per style: Classic, Terminal, Window, Profile, Sky, Live, Glitch
Styles.js    the list of styles shown in Style › Greeter (the first is the default)
qmldir       the components below
```

| Component | What it is |
|---|---|
| `LoginForm`, `PasswordField`, `UserPicker`, `SessionPicker` | logging in |
| `ClockBlock`, `Weather`, `StatusIndicators`, `CapsLockWatcher` | what is shown around it |
| `Avatar`, `Pill`, `MenuRow`, `DropMenu`, `PowerButton`, `LoginCorner` | small parts |
| `LoginBackground`, `FadeOverlay`, `ScreenIdle`, `Style` | background, fades, screen off, colors |

## Add a style

1. Copy `styles/Classic.qml` to `styles/MyStyle.qml`. It gets `ctl` (the
   login logic), `lock` (true on the lock screen), `primary` and `background`.
2. Add one object to `Styles.js`.
3. Pick it in Control Menu › Style › Greeter.

## Notes

- `lock: true` hides the user and session pickers.
- `Live` shows your screensaver design; `Sky` follows the weather.
- The greeter runs as another user from `/etc/greetd/quickshell`, so after
  changing files here run `scripts/sync-greeter.sh` (or pick the style
  again).
- Test: `qs ipc call lock preview` and `qs -p ~/.config/quickshell/greeter.qml`.
