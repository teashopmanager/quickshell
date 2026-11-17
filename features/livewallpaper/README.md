# features/livewallpaper/

Video wallpapers: an mp4 or webm plays behind all windows.

| File | What it does |
|---|---|
| `LiveWallpaper.qml` | One window per screen on the bottom layer, above the awww wallpaper. Plays the video, **pauses it while windows are open** on that screen |
| `LiveWallpaperService.qml` | Which video plays (`state/livewallpaper.json`), lists the videos, IPC `livewallpaper` |
| `list-videos.sh` | Lists the videos and makes a thumbnail for each (ffmpeg, cached in `~/.cache/quickshell/live-thumbs`) |

## Use it

Put videos in `wallpapers/live/` and pick one in Control Menu › Style ›
Background › Live. Picking an image turns it off.

```sh
qs ipc call livewallpaper set rain.mp4
qs ipc call livewallpaper off
```

## Settings (`state/livewallpaper.json`)

| Key | Default | Meaning |
|---|---|---|
| `file` | `""` | the video (empty = off) |
| `pauseWithWindows` | `true` | pause while a window is open |
| `muted` | `true` | no sound |

## Needs

`qt6-multimedia`, `qt6-multimedia-ffmpeg`; `ffmpeg` for thumbnails.

## Tips

- 1080p or 1440p H.265 loops of 20–30 s look good and are small.
  `scripts/compress-videos.sh` (if you have it) re-encodes a folder.
- Hardware decoding needs VA-API (`libva-mesa-driver` on AMD). Check with
  the System monitor: Performance › GPU › video decode.
