# scripts/

Helper scripts for the config. They are run by hand or by the Control Menu.
Scripts that belong to one feature live in that feature's folder instead.

| Script | What it does |
|---|---|
| `sync-greeter.sh` | Copies the greeter (`greeter.qml`, `login/`, colors, screensaver designs, weather place) to `/etc/greetd/quickshell`. Run by Style › Greeter; needs sudo |
| `split-appearance.sh` | One-time move of settings from `state/appearance.json` into one file per section. Run with Quickshell stopped |
| `add-theme-icons.sh` | Gives every theme an `"icon"` in its `theme.json`. Safe to run again |
| `find-unused.sh` | Lists files no other file seems to use |
| `test-toggles.sh` | Switches every Toggle on and off and checks the result (`--all` includes Airplane mode) |

Every script explains itself in its header.
