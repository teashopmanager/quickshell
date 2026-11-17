# features/notifications/

The popups for notifications. The notification daemon itself is
`services/NotificationService.qml`; the history is in Control Menu ›
Trigger › Notifications.

| File | What it does |
|---|---|
| `NotificationPopups.qml` | The window in a screen corner that stacks the cards |
| `NotificationCard.qml` | One card: icon or glyph, app, title, text, image, actions, countdown |

## Settings (`state/notifications.json`)

`position`, `width`, `timeout`, `maxVisible`, `iconSize`, `bodyLines`,
`showProgress`, `doNotDisturb`.

## Notes

- Do Not Disturb hides popups; critical notifications still show.
- A custom glyph: `notify-send -h string:x-quickshell-glyph:<glyph> ...`,
  or `none` for no icon.
- The window is only as big as the cards, so the rest of the screen stays clickable.
