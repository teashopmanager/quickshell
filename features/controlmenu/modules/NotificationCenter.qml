/**
 * NotificationCenter.qml
 * ------------------------------------------------------------
 * Control Menu entry for notifications.
 *
 * HOW TO MODIFY:
 * - Change the window in notifications/NotificationWindow.qml.
 * - Change where Back leads with backRoute.
 * - Change how many notifications are kept with historyLimit in
 *   services/NotificationService.qml.
 *
 * NOTE:
 * - Reads everything from services/NotificationService.qml; the
 *   popups themselves live in features/notifications/.
 * - Do Not Disturb is saved as notifications.doNotDisturb in
 *   state/appearance.json, so it survives a restart.
 * - Also opens with: qs ipc call notificationcenter toggle
 *   and from the Control Menu route trigger.notifications.
 */

import "../../../services" as Services
import "./notifications" as NotificationParts
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    readonly property var service: Services.NotificationService
    readonly property int count: root.service.history.length
    // Glyph shown in the entry's icon box.
    property string icon: root.service.doNotDisturb ? "󰂛" : "󰂚"
    // Main text of the entry and the window title.
    property string label: "Notifications"
    // Icon color, a theme color name (see Theme.named()).
    property string tint: "blue"
    // Secondary text below the label.
    property string description: (root.count === 0 ? "No notifications" : root.count === 1 ? "1 notification" : root.count + " notifications") + (root.service.doNotDisturb ? "  ·  Do Not Disturb" : "")
    // Extra words that make the entry show up in search.
    property var keywords: ["notification", "history", "dnd", "do not disturb", "clear", "notiser", "stör ej", "rensa"]
    // Control Menu route that Back in the window returns to.
    property string backRoute: "trigger"

    // Opens the Notification Center window.
    function action() {
        window.open();
    }

    NotificationParts.NotificationWindow {
        id: window

        onBackRequested: Quickshell.execDetached(["qs", "ipc", "call", "controlmenu", "openAt", root.backRoute])
    }

    // Open or close the window from keybinds.
    IpcHandler {
        target: "notificationcenter"

        function open(): void {
            window.open();
        }

        function close(): void {
            window.close();
        }

        function toggle(): void {
            window.toggle();
        }
    }

}
