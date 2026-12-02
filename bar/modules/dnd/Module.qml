import QtQuick
import "../../../appearance"
import "../.."
import "../../components"
/**
 * dnd/Module.qml
 * ------------------------------------------------------------
 * dnd: Do Not Disturb for notifications.
 *   left click   on / off
 *   right click  Notification Center (Control Menu › Trigger › Notifications)
 * Reads and writes "doNotDisturb" in state/notifications.json, like the
 * Notification Center.
 *
 * HOW TO MODIFY:
 * - Change where right click leads: edit menuRoute (labels in lowercase,
 *   spaces as "-", levels joined by dots).
 *
 * Category: Desktop (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "magenta"
    readonly property bool on: Appearance.data?.notifications?.doNotDisturb === true
    // Control Menu route opened on right click.
    menuRoute: "trigger.notifications"
    menuButton: Qt.RightButton

    icon: root.on ? "\u{F009B}" : "\u{F009A}"
    textIcon: "dnd"
    iconColor: root.on ? Theme.named("red") : tintColor
    clickable: true
    // Left click: Do Not Disturb on or off (right click opens menuRoute).
    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton)
            Appearance.setValue("notifications", "doNotDisturb", !root.on);

    }
}