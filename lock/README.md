# lock/

The lock screen. It uses the login styles from `login/` in lock mode (only
your password) and PAM to check it.

| File | What it does |
|---|---|
| `Lock.qml` | The session lock (one surface per screen), PAM, screens off after a while, IPC `lock` |
| `LockContent.qml` | Loads the chosen login style for one screen |

```sh
qs ipc call lock lock        # lock now
qs ipc call lock preview     # a safe preview in a normal window
qs ipc call lock isLocked
```

- The look is picked in Control Menu › Style › Greeter (style and background).
- When the screens turn off after locking: `ScreenIdle` in `Lock.qml`.
- hypridle locks after the time set in Setup › Power.
