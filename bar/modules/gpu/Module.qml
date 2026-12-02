import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * gpu/Module.qml
 * ------------------------------------------------------------
 * gpu: how hard the graphics card works.
 *
 * Its clock speed compared to its top speed (Intel xe / i915) or its busy
 * % (AMD), read from /sys every 2 seconds. Hidden when no card is found.
 *   hover  card with the driver, MHz now and max
 * Has a value, so every display works (Graph shows the last 20 s).
 * Variants (edit mode): Percent (34%), MHz (1250 MHz).
 *
 * NOTE: Intel's speed is a good sign of load, not an exact busy %.
 *
 * Category: System (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "blue"
    // Found once: "xe" / "i915" / "amd", the file with the speed (or
    // busy %), and the file with the top speed.
    property string driver: ""
    property string nowFile: ""
    property string maxFile: ""
    property int now: 0
    property int max: 0
    readonly property int percent: root.driver === "amd" ? root.now : root.max > 0 ? Math.round(root.now * 100 / root.max) : 0

    variants: ["percent", "mhz"]
    variantLabels: ({
        "mhz": "MHz"
    })
    visible: root.driver !== ""
    icon: "\u{F08AE}"
    textIcon: "gpu"
    label: root.variant === "mhz" && root.driver !== "amd" ? root.now + " MHz" : root.percent + "%"
    value: root.percent / 100
    iconColor: root.percent >= 90 ? BarColors.warning : tintColor

    // Finds the card's files once.
    Process {
        running: true
        command: ["sh", "-c", "for c in /sys/class/drm/card[0-9]*; do d=$c/device; " + "if [ -r $d/tile0/gt0/freq0/act_freq ]; then echo xe $d/tile0/gt0/freq0/act_freq $d/tile0/gt0/freq0/max_freq; exit; fi; " + "if [ -r $c/gt_act_freq_mhz ]; then echo i915 $c/gt_act_freq_mhz $c/gt_RP0_freq_mhz; exit; fi; " + "if [ -r $d/gpu_busy_percent ]; then echo amd $d/gpu_busy_percent -; exit; fi; done"]

        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(" ");
                if (parts.length < 3)
                    return ;

                root.driver = parts[0];
                root.nowFile = parts[1];
                root.maxFile = parts[2] === "-" ? "" : parts[2];
            }
        }

    }

    FileView {
        id: nowView

        path: root.nowFile
        printErrors: false
        onLoaded: root.now = parseInt(nowView.text()) || 0
    }

    FileView {
        id: maxView

        path: root.maxFile
        printErrors: false
        onLoaded: root.max = parseInt(maxView.text()) || 0
    }

    Timer {
        interval: 2000
        running: root.nowFile !== "" && root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: nowView.reload()
    }

    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "Driver"
                value: root.driver
            }

            PopoutRow {
                name: root.driver === "amd" ? "Busy" : "Now"
                value: root.driver === "amd" ? root.now + " %" : root.now + " MHz"
            }

            PopoutRow {
                visible: root.driver !== "amd"
                name: "Max"
                value: root.max + " MHz"
            }

        }

    }

}
