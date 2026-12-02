import "../.."
import "../../components"
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * brightness/Module.qml
 * ------------------------------------------------------------
 * Screen brightness: read from /sys/class/backlight, set with brightnessctl.
 *   scroll  brightness ±5 %
 *   hover   a slider slides out (drag or click to set)
 *
 * HOW TO MODIFY:
 * - Change the step in onScrolled ("5%+" / "5%-").
 * - Change how often it reads in the Timer (ms); reading a file is cheap.
 *
 * NOTE: hidden when there is no backlight (only external screens).
 * The value is read from the backlight files (no process every
 * 2 s). Changes made elsewhere (keys, other apps) show within a second.
 *
 * Category: System (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "yellow"
    // The backlight folder, e.g. /sys/class/backlight/intel_backlight ("" = none found).
    property string device: ""
    property int maxBrightness: 0
    property int percent: 0

    // Sets brightness in percent (0-100); never fully dark.
    function setPercent(value) {
        Quickshell.execDetached(["brightnessctl", "-q", "set", Math.max(1, Math.round(value)) + "%"]);
        root.percent = Math.max(1, Math.round(value));
        readSoon.restart();
    }

    visible: root.device !== ""
    // Short word instead of the icon in text styles (Terminal).
    textIcon: "bri"
    icon: percent >= 80 ? "󰃠" : percent >= 60 ? "󰃟" : percent >= 40 ? "󰃞" : percent >= 20 ? "󰃝" : "󰃜"
    label: percent + "%"
    // 0-1 for the displays (bar, ring, ...).
    value: percent / 100
    onScrolled: (delta) => {
        Quickshell.execDetached(["brightnessctl", "-q", "set", delta > 0 ? "5%+" : "5%-"]);
        readSoon.restart();
    }

    // Slider on hover.
    expand: Component {
        BarSlider {
            value: root.percent / 100
            color: root.paint
            onMoved: (value) => {
                return root.setPercent(value * 100);
            }
        }

    }

    // Finds the first backlight device once.
    Process {
        running: true
        command: ["sh", "-c", "for d in /sys/class/backlight/*; do [ -f \"$d/brightness\" ] && echo \"$d\" && cat \"$d/max_brightness\" && exit; done"]

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                root.maxBrightness = parseInt(lines[1]) || 0;
                root.device = root.maxBrightness > 0 ? lines[0] : "";
            }
        }

    }

    FileView {
        id: file

        path: root.device !== "" ? root.device + "/brightness" : ""
        printErrors: false
        onLoaded: {
            const value = parseInt(file.text());
            if (!isNaN(value) && root.maxBrightness > 0)
                root.percent = Math.round(value * 100 / root.maxBrightness);

        }
    }

    Timer {
        interval: 1000
        running: root.device !== ""
        repeat: true
        triggeredOnStart: true
        onTriggered: file.reload()
    }

    Timer {
        id: readSoon

        interval: 120
        onTriggered: file.reload()
    }

}
