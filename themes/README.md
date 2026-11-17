# themes/

One folder per color theme. The active one is picked in Control Menu ›
Style › Theme and colors the whole shell, the terminal (kitty) and the
prompt.

```
themes/<id>/theme.json
```

## theme.json

```json
{
  "name": "Sakura",
  "icon": "✿",
  "mode": "dark",
  "colors":   { "background", "surface", "surfaceHover", "textPrimary", "textSecondary",
                "accent", "border", "success", "warning", "error" },
  "terminal": { "foreground", "background", "cursor", "selection",
                "black", "red", ..., "brightWhite" },
  "extra":    { "orange", "muted", ... },
  "wallpaper": "optional: an image to switch to with the theme"
}
```

- `colors` is what the shell uses (`Theme.background`, `Theme.accent`, ...).
- `terminal` goes to kitty and is also what `Theme.named("red")` returns;
  missing ones are made from `colors`.
- `extra` holds more named colors (`Theme.named("orange")`).
- `icon` is shown in the terminal prompt and the theme list.

## Add a theme

Copy a folder, rename it, edit `theme.json`. It shows up in Style › Theme.
