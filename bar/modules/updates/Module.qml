import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * updates/Module.qml
 * ------------------------------------------------------------
 * updates: number of package updates (pacman + AUR), hidden when 0.
 *   left click   update in a terminal (yay -Syu), then count again
 *   right click  count again now
 * Counts at start and every 30 minutes.
 * Needs pacman-contrib (checkupdates):  sudo pacman -S pacman-contrib
 * Change terminal if you don't use kitty.
 *
 * Category: System (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "orange"
    readonly property string terminal: "kitty"
    readonly property int intervalMinutes: 30
    property int count: 0

    visible: root.count > 0
    icon: "\u{F06B0}"
    textIcon: "upd"
    label: String(root.count)
    iconColor: tintColor
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.RightButton)
            countProcess.running = true;
        else if (!updateProcess.running)
            updateProcess.running = true;
    }

    // checkupdates syncs a temporary database, so it never touches pacman's own.
    Process {
        id: countProcess

        command: ["sh", "-c", "{ checkupdates 2>/dev/null; command -v yay >/dev/null && yay -Qua 2>/dev/null; } | grep -c ."]

        stdout: StdioCollector {
            onStreamFinished: root.count = parseInt(text) || 0
        }
    }

    // Opens a terminal with the update and waits until it is closed.
    Process {
        id: updateProcess

        command: [root.terminal, "-e", "sh", "-c", "yay -Syu; echo; read -p 'Done - press Enter to close' _"]
        onExited: countProcess.running = true
    }

    Timer {
        interval: root.intervalMinutes * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: countProcess.running = true
    }

    // Count and what the clicks do.
    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "Updates"
                value: root.count + (root.count === 1 ? " package" : " packages")
            }

            PopoutRow {
                name: "Click"
                value: "update in " + root.terminal
                valueColor: BarColors.muted
            }

            PopoutRow {
                name: "Right click"
                value: "count again"
                valueColor: BarColors.muted
            }

        }

    }

}
