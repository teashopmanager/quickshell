import QtQuick
import Quickshell
import Quickshell.Io

// Reads the Caps Lock LED. `active` is true while Caps Lock is on.
Scope {
    id: root

    property bool active: false
    property bool watching: true

    Process {
        id: reader
        command: ["sh", "-c", "cat /sys/class/leds/*capslock*/brightness 2>/dev/null | sort -r | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: root.active = text.trim() !== "" && text.trim() !== "0"
        }
    }

    Timer {
        interval: 400
        running: root.watching
        repeat: true
        triggeredOnStart: true
        onTriggered: reader.running = true
    }
}
