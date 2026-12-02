# ui/

Shared components. Every window and menu is built from these, so they all
look and behave the same. Use them instead of plain QtQuick types.

| Component | What it is |
|---|---|
| `CenteredPopup.qml` | A centered window with background, shadow and open/close animation. **Only exists while open**; `keepLoaded: true` keeps it |
| `TransitionContainer.qml` | The open/close animations (fade, slide, scale, zoom, slideUp, pop) |
| `SearchField.qml` | Search box: ↑ ↓ / Ctrl+P N move, Enter accept, Esc cancel, other keys to `onKeyPressed` |
| `SelectableItem.qml` | A list row with hover and selection |
| `KeyHints.qml` | The key hints line at the bottom of windows |
| `ConfirmPopup.qml` | "Are you sure?" before something that can't be undone: `confirm.ask(title, message, "Delete", () => ...)`. Enter / Y yes, Esc / N no; `danger: false` for a plain question. Used by Saved bars › Delete |
| `CustomText.qml` | Text in the theme font (`variant`: body, title, caption, secondary) |
| `CustomTextField.qml`, `CustomButton.qml`, `IconButton.qml`, `CustomToggle.qml`, `CustomSlider.qml` | inputs |
| `Card.qml`, `PageHeader.qml`, `SectionHeader.qml`, `CustomFlickable.qml` | layout |
| `TextUtils.js` | text helpers |

## A window, the usual way

```qml
import "../../../ui" as Common

Common.CenteredPopup {
    id: popup
    contentWidth: 560
    contentHeight: 640

    ColumnLayout {
        anchors.fill: parent
        Common.SearchField { id: searchField; Layout.fillWidth: true }
        ListView { model: popup.windowActive ? root.rows : [] ... }
        Common.KeyHints { leftText: "↑ ↓ Navigate"; rightText: "Esc Close" }
    }
}
```

`popup.open()`, `close()`, `toggle()`; `isOpen`, `windowActive`. Lists use
`popup.windowActive ? model : []` so their rows are freed while closed.
`features/controlmenu/modules/setup/TimezoneWindow.qml` is a good example.
