# assets/

Images used by the shell, for example logos in the About window.

```
assets/icons/   arch-linux.svg, hyprland.svg, neovim.svg, quickshell.svg
```

- Use them with `Qt.resolvedUrl("../../assets/icons/name.svg")` (count the `../`).
- SVG needs the `qt6-svg` package; PNG works without it.
- Icons in the bar and menus are **Nerd Font glyphs**, not files here.
