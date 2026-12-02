import QtQuick
import Quickshell
import "../../../services" as Services
import "../.."
import "../../components"
/**
 * notifications/Module.qml
 * ------------------------------------------------------------
 * notifications: how many notifications you have, and Do Not Disturb.
 *   left click   Notification Center (Control Menu)
 *   right click  Do Not Disturb on / off
 *   hover        card with the latest ones
 * The bell pulses after a new notification until you open the center.
 * Variants (edit mode): Count, Dot (no number), Icon only.
 *
 * HOW TO MODIFY:
 *   latest: how many the card shows. Reads services/NotificationService.qml
 *   (history, doNotDisturb).
 *
 * Category: Desktop (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "yellow"
    readonly property var service: Services.NotificationService
    // Newest first (NotificationService adds new ones at the start).
    readonly property var history: root.service.history ?? []
    readonly property int count: root.history.length
    readonly property bool dnd: root.service.doNotDisturb === true
    readonly property int latest: 3
    // Something new since the center was last opened.
    property bool unread: false
    property int seen: 0

    // A notification's summary (else its body) and app name.
    function summary(n) {
        return n ? (n.summary || n.body || "") : "";
    }

    function appName(n) {
        return n ? (n.appName || "") : "";
    }

    variants: ["count", "dot", "icon"]
    variantLabels: ({
        "icon": "Icon only"
    })
    icon: root.dnd ? "\u{F0A91}" : root.unread && root.variant === "dot" ? "\u{F0178}" : "\u{F009A}"
    textIcon: "not"
    label: root.variant === "count" && root.count > 0 ? String(root.count) : ""
    iconColor: root.dnd ? BarColors.muted : tintColor
    pulse: root.unread && !root.dnd
    pulseLabel: "Pulse on new"
    clickable: true
    // Opened from onClicked below (menuButton none), so a left click can
    // also mark everything as read.
    menuRoute: "trigger.notifications"
    menuButton: Qt.NoButton
    onCountChanged: {
        if (root.count > root.seen)
            root.unread = true;

        root.seen = root.count;
    }
    onClicked: (mouse) => {
        if (mouse.button === Qt.RightButton) {
            root.service.setDoNotDisturb(!root.dnd);
        } else if (mouse.button === Qt.LeftButton) {
            root.unread = false;
            root.openMenu();
        }
    }
    // Opening the center (left click, menuRoute) counts as reading them.
    onPopoutOpenChanged: {
        if (root.popoutOpen)
            root.unread = false;

    }
    Component.onCompleted: root.seen = root.count

    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "Notifications"
                value: root.count === 0 ? "none" : String(root.count)
            }

            PopoutRow {
                name: "Do Not Disturb"
                value: root.dnd ? "on" : "off"
                valueColor: root.dnd ? BarColors.warning : BarColors.foreground
            }

            Repeater {
                model: root.history.slice(0, root.latest)

                delegate: PopoutRow {
                    required property var modelData

                    minWidth: 240
                    name: root.appName(modelData)
                    value: {
                        const text = root.summary(modelData);
                        return text.length > 34 ? text.slice(0, 34) + "…" : text;
                    }
                }

            }

        }

    }

}
