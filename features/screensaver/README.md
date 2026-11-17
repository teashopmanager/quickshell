# features/screensaver/

The screensaver: a design on every screen that closes when you move the
mouse or press a key. It doesn't lock the computer.

| File | What it does |
|---|---|
| `Screensaver.qml` | The windows, closing on input, IPC `screensaver` |
| `designs/Designs.js` | The list of designs (id, label, icon, description, file) |
| `designs/*.qml` | One file per design |

## Designs

Starfield, Terminal rain, Bouncing logo, Elements, Lanterns, Spores and
Window (`Curtain.qml`,
an overgrown window whose sky follows the real time of day).

## Add a design

1. Copy a design in `designs/`, e.g. `Spores.qml`.
2. Add one line to `designs/Designs.js`.
3. It shows up in Style › Screensaver and as a live greeter style.

Draw with `Canvas` + `FrameAnimation`, cap the frame rate with an `fps`
property, and stop when not visible (`running: root.visible`).

## Start it

```sh
qs ipc call screensaver start
qs ipc call screensaver preview curtain
```

hypridle starts it after the idle time set in Setup › Power (Toggle ›
Screensaver turns it off).
