import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * caffeine/Module.qml
 * ------------------------------------------------------------
 * caffeine: keeps the computer awake (no screensaver, no lock, no blanking).
 *   click  on / off
 * Uses the same script as Control Menu › Trigger › Toggle › Caffeine, so
 * both always show the same state. The script holds a systemd-inhibit
 * lock (hypridle respects it) and a flag file this module reads:
 *     $XDG_RUNTIME_DIR/quickshell-caffeine
 * Cleared at reboot.
 *
 * Category: Desktop (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "orange"
    readonly property string script: Quickshell.env("HOME") + "/.config/quickshell/features/controlmenu/modules/toggle/toggles.sh"
    readonly property string flag: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/quickshell-caffeine"
    property bool on: false

    icon: root.on ? "\u{F0176}" : "\u{F06CA}"
    textIcon: "caf"
    label: root.on ? "On" : ""
    iconColor: root.on ? tintColor : BarColors.muted
    clickable: true
    onClicked: toggleProcess.running = true

    // Switches it, then reads the flag again.
    Process {
        id: toggleProcess

        command: [root.script, "toggle", "caffeine"]
        onExited: flagFile.reload()
    }

    // Reads the flag file: loaded = on, missing = off.
    FileView {
        id: flagFile

        path: root.flag
        printErrors: false
        onLoaded: root.on = true
        onLoadFailed: root.on = false
    }

    // Checks the flag every second (the Control Menu may change it).
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: flagFile.reload()
    }
}
