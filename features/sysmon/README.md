# features/sysmon/

The System monitor: a task manager plus btop and nvtop in one window.

| File | What it does |
|---|---|
| `SystemMonitor.qml` | The window, both tabs, keys and IPC `sysmon` |
| `sysmon.py` | Reads everything from `/proc` and `/sys` once a second, **only while the window is open** |
| `Graph.qml`, `Meter.qml`, `Stat.qml`, `InfoCard.qml` | Graphs, bars, big numbers, cards |

## Tabs

- **Processes:** programs grouped (Brave with all its helpers), filters
  Apps / All mine / System, search, sort by CPU, memory or GPU, tree view,
  details (state, user, threads, priority, disk I/O, VRAM, video decode).
  End, force kill, pause/resume and priority.
- **Performance:** CPU and GPU side by side (usage, temperature, clocks,
  per core, video decode and encode, VRAM, power, load), plus memory,
  network, disk, battery (power, health, cycles) and every sensor.

## Keys

Processes: type to search · ↑ ↓ · → ← open/close a group · Del end ·
Shift+Del kill · Alt+P pause · Alt+↑ ↓ priority · Alt+C/M/G sort ·
Alt+1/2/3 filter · Alt+T tree · Tab Performance · Esc clear / close.

## Open

```sh
qs ipc call sysmon processes      # e.g. Ctrl+Shift+Esc
qs ipc call sysmon performance
```

## Change things

- Window size: `widthShare`, `heightShare` in `SystemMonitor.qml`.
- Colors: the `*Color` properties (theme color names).
- A new value: add it to `sample()` in `sysmon.py`, show it from `root.sample`.

## Notes

- GPU per program comes from `/proc/<pid>/fdinfo`, so only your own
  processes; network per program would need root.
- A higher priority than normal needs root and shows an error.
