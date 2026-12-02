import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * recording/Module.qml
 * ------------------------------------------------------------
 * A pulsing red dot and the time (󰑊 01:23) while gpu-screen-recorder
 * records. Hidden otherwise. Click to stop the recording.
 *
 * The start time comes from `capture.sh status`, so the time is right
 * even if Quickshell restarts in the middle of a recording.
 *
 * Category: Sound and media (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "red"
    readonly property string scriptPath: Qt.resolvedUrl("../../../features/controlmenu/modules/capture/capture.sh").toString().replace(/^file:\/\//, "")
    property bool recording: false
    property int startedAt: 0      // seconds since 1970
    property int elapsed: 0        // seconds

    // 83 → "01:23", 3723 → "1:02:03"
    function formatTime(seconds) {
        const h = Math.floor(seconds / 3600);
        const m = Math.floor(seconds % 3600 / 60);
        const s = seconds % 60;
        const pad = value => String(value).padStart(2, "0");
        return (h > 0 ? h + ":" + pad(m) : pad(m)) + ":" + pad(s);
    }

    visible: recording
    clickable: true
    icon: "󰑊"
    iconColor: tintColor
    pulse: recording
    pulseLabel: "Pulse while recording"
    label: formatTime(elapsed)
    alwaysLabel: true

    onClicked: {
        stopProcess.command = ["bash", root.scriptPath, "stop"];
        stopProcess.startDetached();
        root.recording = false;
    }

    // Checks every second whether a recording is running.
    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            if (!statusProcess.running)
                statusProcess.running = true;
            if (root.recording && root.startedAt > 0)
                root.elapsed = Math.max(0, Math.floor(Date.now() / 1000) - root.startedAt);
        }
    }

    // Reads "recording <start time>" or "idle".
    Process {
        id: statusProcess
        command: ["bash", root.scriptPath, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = this.text.trim().split(/\s+/);
                root.recording = parts[0] === "recording";
                root.startedAt = root.recording ? (parseInt(parts[1]) || Math.floor(Date.now() / 1000)) : 0;
                if (!root.recording)
                    root.elapsed = 0;
            }
        }
    }

    Process {
        id: stopProcess
    }
}
