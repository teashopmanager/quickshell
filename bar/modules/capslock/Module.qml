import "../.."
import "../../components"
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * capslock/Module.qml
 * ------------------------------------------------------------
 * Shows "CAPS" while Caps Lock is on, hidden otherwise.
 * Reads every keyboard's Caps Lock LED in /sys/class/leds (no root needed)
 * and shows CAPS if any of them is on, so it works with several keyboards.
 *
 * Category: Desktop (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "accent"
    property bool on: false

    visible: root.on
    icon: "\u{F0632}"
    textIcon: "cap"
    label: "CAPS"
    alwaysLabel: !BarStyle.compact
    iconColor: tintColor
    labelColor: BarColors.accent
    bold: true

    // Prints "1" if any Caps Lock LED is on.
    Process {
        id: check

        command: ["sh", "-c", "cat /sys/class/leds/*::capslock/brightness 2>/dev/null | grep -qv '^0$' && echo 1 || echo 0"]

        stdout: StdioCollector {
            onStreamFinished: root.on = text.trim() === "1"
        }

    }

    Timer {
        interval: 400
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!check.running)
                check.running = true;

        }
    }

}
