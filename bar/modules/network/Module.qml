/**
 * network/Module.qml
 * ------------------------------------------------------------
 * Network status through nmcli: ethernet, Wi-Fi name and signal, or off.
 * Updates as soon as NetworkManager changes something.
 *   left click   internet on / off (all networking: Wi-Fi and ethernet)
 *   right click  Control Menu › Setup › Wi-Fi
 */

import "../.."
import "../../components"
import QtQuick
import Quickshell
import Quickshell.Io

// HOW TO MODIFY:
// - Change where right click leads: edit menuRoute (labels in lowercase,
//   spaces as "-", levels joined by dots).
// - Swap the buttons: change menuButton and the button checked in onClicked.
// - Only Wi-Fi instead of all networking: use ["nmcli", "radio", "wifi", ...]
//   in onClicked.
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "pink"
    readonly property var wifiIcons: ["󰤯", "󰤟", "󰤢", "󰤥", "󰤨"]
    // Networking state from the last nmcli read, used by left click.
    property bool networkingOn: true
    // True when networking or the Wi-Fi radio is switched off; draws the module red.
    property bool isOff: false
    // For the hover card: "Wi-Fi", "Ethernet" or "", network name, signal % and IP.
    property string kind: ""
    property string ssid: ""
    property int strength: 0
    property string address: ""

    function parse(text) {
        const [devices, wifiList, radio, connectivity, networking, route] = text.split("---\n").map((part) => {
            return part.trim();
        });
        const deviceLines = devices.split("\n").map((line) => {
            return line.split(":");
        });
        const isUp = (type) => {
            return deviceLines.some((fields) => {
                return fields[0] === type && (fields[1] ?? "").startsWith("connected");
            });
        };
        const online = connectivity === "full";
        networkingOn = networking === "enabled";
        isOff = false;
        // "1.1.1.1 via 10.0.0.1 dev wlan0 src 10.0.0.24 ..." -> "10.0.0.24".
        address = ((route ?? "").match(/src (\S+)/) || [])[1] ?? "";
        kind = "";
        ssid = "";
        strength = 0;
        if (!networkingOn) {
            icon = "󰖪";
            label = "";
            isOff = true;
        } else if (isUp("ethernet")) {
            icon = "󰈀";
            label = online ? "wired" : "no internet";
            kind = "Ethernet";
        } else if (isUp("wifi")) {
            // The connected network's line starts with "*".
            const line = wifiList.split("\n").find((entry) => {
                return entry.startsWith("*");
            }) ?? "";
            const fields = line.split(":");
            strength = parseInt(fields[1]) || 0;
            icon = wifiIcons[Math.min(4, Math.floor(strength / 20))];
            label = fields.slice(2).join(":").replace(/\\:/g, ":");
            kind = "Wi-Fi";
            ssid = label;
        } else if (radio === "disabled") {
            icon = "󰖪";
            label = "wifi off";
            isOff = true;
        } else {
            icon = "󰤮";
            label = "offline";
        }
    }

    // Control Menu route opened on right click.
    menuRoute: "setup.wi-fi"
    menuButton: Qt.RightButton
    // Short word instead of the icon in text styles (Terminal).
    textIcon: "net"
    icon: "󰤮"
    label: "offline"
    // Red when switched off, like volume when muted.
    iconColor: root.isOff ? BarColors.error : tintColor
    labelColor: root.isOff ? BarColors.error : BarColors.foreground
    clickable: true
    // Left click: all networking on or off; nmcli monitor triggers the refresh.
    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton)
            Quickshell.execDetached(["nmcli", "networking", root.networkingOn ? "off" : "on"]);

    }

    // Network, signal and IP on hover.
    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "Connection"
                value: root.kind !== "" ? root.kind : root.label !== "" ? root.label : "Off"
            }

            PopoutRow {
                visible: root.ssid !== ""
                name: "Network"
                value: root.ssid
            }

            PopoutRow {
                visible: root.kind === "Wi-Fi"
                name: "Signal"
                value: root.strength + " %"
            }

            PopoutRow {
                visible: root.address !== ""
                name: "IP address"
                value: root.address
            }

            PopoutRow {
                name: "Click"
                value: root.networkingOn ? "turn off" : "turn on"
                valueColor: BarColors.muted
            }

        }

    }

    Process {
        id: reader

        command: ["sh", "-c", "nmcli -t -f TYPE,STATE device; echo ---; " + "nmcli -t -f IN-USE,SIGNAL,SSID device wifi list --rescan no; echo ---; " + "nmcli radio wifi; echo ---; " + "nmcli networking connectivity; echo ---; " + "nmcli networking; echo ---; " + "ip -4 -o route get 1.1.1.1 2>/dev/null"]

        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }

    }

    // Listens for changes from NetworkManager.
    Process {
        running: true
        command: ["nmcli", "monitor"]

        stdout: SplitParser {
            onRead: refreshSoon.restart()
        }

    }

    Timer {
        id: refreshSoon

        interval: 500
        onTriggered: reader.running = true
    }

    // Updates the signal strength every 10 seconds anyway.
    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: reader.running = true
    }

}
