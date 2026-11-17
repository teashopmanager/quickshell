# greeter/

Files for the **login screen** (greetd). The login screen itself is
`greeter.qml` in the config root and uses the same styles as the lock
screen (`login/`).

| File | Copied to | What it does |
|---|---|---|
| `config.toml` | `/etc/greetd/config.toml` | greetd starts a small Hyprland session for the greeter |
| `hyprland.lua` | `/etc/greetd/` | That session: keyboard layout, no animations, runs `qs -p /etc/greetd/quickshell/greeter.qml` and exits after login |

## Set up

1. `sudo pacman -S greetd` and enable it: `sudo systemctl enable greetd`.
2. Copy `config.toml` and `hyprland.lua` to `/etc/greetd/` (check the paths in them).
3. Pick a style in Control Menu › Style › Greeter. That runs
   `scripts/sync-greeter.sh`, which copies `greeter.qml`, `login/`, your
   colors and screensaver designs to `/etc/greetd/quickshell/`.

## Test without logging out

```sh
qs -p ~/.config/quickshell/greeter.qml
```

Outside greetd it runs in test mode: any password works, nothing starts.
