# state/

**Your personal settings.** The Control Menu writes them; the shell reads
them live (edit a file and it applies at once).

These files are **not in git** (see `.gitignore`). Every file is optional:
the shell uses built-in defaults when one is missing and creates it on the
first change. Only this README and `.gitkeep` are in git, so the folder
exists.

| File | Holds | Set in |
|---|---|---|
| `appearance.json` | theme, font, sizes, effects, window sizes | Style |
| `bar.json` | bar style, position, layout, module looks, Behavior, plugin settings (world clocks, timer, ...) | Style › Bar, edit mode |
| `bar-presets.json` | saved bars, each a complete copy of `bar.json` | Style › Bar › Saved bars |
| `wallpaper.json` | current image, transition, slideshow | Style › Background |
| `livewallpaper.json` | the playing video | Style › Background › Live |
| `notifications.json` | popup position, timeout, Do Not Disturb | Trigger › Notifications |
| `screensaver.json` | design | Style › Screensaver |
| `switcher.json` | style, delay | Style › Switcher |
| `terminal.json` | prompt style, opacity, font size | Style › Terminal |
| `greeter.json` | login and lock style, background | Style › Greeter |
| `weather.json` | your weather place | Setup › Location |
| `hidden-apps.json` | apps hidden from the launcher | Launcher (Ctrl+H) |
| `git.json` | where Projects looks for repos; repos with their own history folder (also used by the bar's project plugins) | Projects (New repo), or by hand |
| `worktime.json` | minutes per project per day, the last 14 days | the bar's worktime plugin |

Want them backed up? Remove the `state/*` lines from `.gitignore`. Note
that `weather.json` then shows where you live.
