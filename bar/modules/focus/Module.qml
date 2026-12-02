import QtQuick
import Quickshell
import "../.."
import "../../components"
/**
 * focus/Module.qml
 * ------------------------------------------------------------
 * focus: a focus session: Do Not Disturb and a countdown, optionally with a calmer saved bar.
 *
 *   left click   start / stop (Do Not Disturb and the bar go back)
 *   right click  Plugin settings › Focus (length, which bar)
 *   hover        card with the time left and when it ends
 * Sends a notification when the time is up. Has a value, so
 * Display › Ring shows the time left as a ring.
 * Variants (edit mode): Countdown (focus 18:42), Minutes (19m).
 *
 * HOW TO MODIFY:
 *   The session itself is bar/BarFocus.qml. Length and bar:
 *   Control Menu › Style › Bar › Plugin settings › Focus.
 *
 * Category: Development (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Edit mode › Settings and right click open these (Control Menu).
    settingsRoute: "style.bar.plugin-settings.focus"
    menuRoute: "style.bar.plugin-settings.focus"
    menuButton: Qt.RightButton
    // Own color in colored looks (edit mode can change it).
    tint: "red"
    variants: ["countdown", "minutes"]
    icon: BarFocus.active ? "\u{F08C9}" : "\u{F04FE}"
    iconColor: BarFocus.active ? tintColor : BarColors.muted
    textIcon: "focus"
    label: !BarFocus.active ? (root.variant === "minutes" ? BarStyle.focusMinutes + "m" : "focus") : root.variant === "minutes" ? Math.ceil(BarFocus.remaining / 60) + "m" : BarFocus.clock(BarFocus.remaining)
    value: BarFocus.active && BarFocus.total > 0 ? BarFocus.remaining / BarFocus.total : -1
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton)
            BarFocus.toggle();

    }

    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "Focus"
                value: BarFocus.active ? BarFocus.clock(BarFocus.remaining) + " left" : "not running"
            }

            PopoutRow {
                visible: BarFocus.active
                name: "Ends"
                value: Qt.formatTime(new Date(BarFocus.endsAt), "HH:mm")
            }

            PopoutRow {
                name: "Length"
                value: BarStyle.focusMinutes + " min" + (BarStyle.focusBar !== "" ? "  ·  bar " + BarStyle.focusBar : "")
                valueColor: BarColors.muted
            }

            PopoutRow {
                name: "Click"
                value: BarFocus.active ? "stop early" : "start (Do Not Disturb on)"
                valueColor: BarColors.muted
            }

        }

    }

}
