# appearance/

The look of the whole shell: colors, fonts, sizes and effects. Every other
part reads these singletons, so a change here (or in the Control Menu) shows
up everywhere at once. Nothing has hardcoded colors or sizes.

| File | What it does |
|---|---|
| `Appearance.qml` | Reads and writes the settings in `state/` (one file per section, see `sectionFiles`). Has a `defaults` object with every fallback. `setValue(group, key, value)` saves a change. |
| `Theme.qml` | What components use: `background`, `surface`, `textPrimary`, `accent`, `fontMedium`, `spacingMd`, `radiusLg`, ... plus `named("blue")` for theme colors and `tint(base, color, amount)`. |
| `ThemeManager.qml` | Lists the themes in `themes/`, switches with `setTheme(id)`. |
| `FontManager.qml` | Lists installed fonts, switches with `setFont(name)`. |
| `WindowSizes.qml` | The size of every popup (`popups` in `state/appearance.json`). |
| `qmldir` | Makes the files above singletons. A new singleton needs a line here. |

## Use it

```qml
import "../../appearance" as Style   // count the ../ from your file

Rectangle {
    color: Style.Theme.surface
    radius: Style.Theme.radiusMd
}
```

## Change things

| To change | Do this |
|---|---|
| Theme, font | Control Menu › Style |
| A default value | `defaults` in `Appearance.qml` |
| A window size | `popups` in `state/appearance.json`, or the default in `WindowSizes.qml` |
| Add a theme color name | `named()` in `Theme.qml` looks in the theme's `terminal`, then `extra`, then mixed colors |

## Notes

- `Theme` has no `foreground`, `text` or `fontSize`; use `textPrimary` and `fontMedium`.
- Terminal colors are strings: use `Qt.darker(color, 1)` before reading `.r/.g/.b`.
- Settings files are watched: saving one applies it live.
