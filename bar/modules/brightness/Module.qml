import "../.."
import "../../components"
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * brightness/Module.qml
 * ------------------------------------------------------------
 * Screen brightness through brightnessctl.
 *   scroll  brightness ±5 %
 *
 * HOW TO MODIFY:
 * - Change the step in onScrolled ("5%+" / "5%-").
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "yellow"
    property int percent: 0

    // Short word instead of the icon in text styles (Terminal).
    textIcon: "bri"
    icon: percent >= 80 ? "󰃠" : percent >= 60 ? "󰃟" : percent >= 40 ? "󰃞" : percent >= 20 ? "󰃝" : "󰃜"
    label: percent + "%"
    onScrolled: (delta) => {
        Quickshell.execDetached(["brightnessctl", "set", delta > 0 ? "5%+" : "5%-"]);
        refreshSoon.restart();
    }

    // brightnessctl -m prints: device,class,current,percent%,max
    Process {
        id: reader

        command: ["brightnessctl", "-m"]

        stdout: SplitParser {
            onRead: (data) => {
                return root.percent = parseInt(data.split(",")[3]);
            }
        }

    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: reader.running = true
    }

    Timer {
        id: refreshSoon

        interval: 100
        onTriggered: reader.running = true
    }

}
