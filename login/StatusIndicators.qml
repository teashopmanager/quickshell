import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.UPower

// Keyboard layout (click to switch), network and battery.
Row {
    id: root

    signal layoutSwitched()

    spacing: Style.px(12)

    // --- Keyboard layout ---
    property string layout: ""

    function layoutShort(name) {
        const n = name.toLowerCase()
        if (n.startsWith("swedish")) return "SE"
        if (n.startsWith("english")) return "EN"
        return name.slice(0, 2).toUpperCase()
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout")
                root.layout = event.data.slice(event.data.indexOf(",") + 1)
        }
    }

    Process {
        running: true
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const keyboards = JSON.parse(text).keyboards ?? []
                    const main = keyboards.find(k => k.main) ?? keyboards[0]
                    if (main) root.layout = main.active_keymap
                } catch (e) {}
            }
        }
    }

    // --- Network ---
    property string networkIcon: ""
    readonly property var wifiIcons: ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"]

    function parseNetwork(text) {
        const [devices, wifiList] = text.split("---\n")
        const up = type => devices.split("\n").some(l => {
            const f = l.split(":")
            return f[0] === type && (f[1] ?? "").startsWith("connected")
        })
        if (up("ethernet")) {
            networkIcon = "󰈀"
        } else if (up("wifi")) {
            const line = (wifiList ?? "").split("\n").find(l => l.startsWith("*")) ?? ""
            const signal = parseInt(line.split(":")[1]) || 0
            networkIcon = wifiIcons[Math.min(4, Math.floor(signal / 20))]
        } else {
            networkIcon = devices.trim() !== "" ? "󰤮" : ""
        }
    }

    Process {
        id: networkReader
        command: ["sh", "-c",
            "nmcli -t -f TYPE,STATE device 2>/dev/null; echo ---; " +
            "nmcli -t -f IN-USE,SIGNAL device wifi list --rescan no 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.parseNetwork(text)
        }
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: networkReader.running = true
    }

    // --- Battery ---
    readonly property UPowerDevice battery: UPower.displayDevice
    readonly property int batteryPercent: Math.round((battery?.percentage ?? 0) * 100)
    readonly property bool charging: battery?.state === UPowerDeviceState.Charging
    readonly property var batteryIcons: ["󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"]

    // --- Pills ---
    Pill {
        visible: root.layout !== ""
        text: "󰌌  " + root.layoutShort(root.layout)
        onClicked: {
            Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"])
            root.layoutSwitched()
        }
    }

    Pill {
        visible: root.networkIcon !== ""
        interactive: false
        text: root.networkIcon
    }

    Pill {
        visible: root.battery?.isLaptopBattery ?? false
        interactive: false
        text: (root.charging ? "󰂄" : root.batteryIcons[Math.min(9, Math.floor(root.batteryPercent / 10))])
              + "  " + root.batteryPercent + "%"
    }
}
