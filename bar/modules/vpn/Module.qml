import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * vpn/Module.qml
 * ------------------------------------------------------------
 * vpn: shows while a VPN or WireGuard tunnel is up, with its name.
 * Hidden otherwise. Checks every 10 seconds.
 *   left click   disconnect it (NetworkManager connections)
 *   hover        card with name, type, device and its IP
 *
 * NOTE: a tunnel started with wg-quick (not NetworkManager) is shown,
 * but needs "sudo wg-quick down <name>" to stop; the click tells you so.
 *
 * Category: Network (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "teal"
    // Up tunnels: [{nm: bool, name, type, device, address}].
    property var tunnels: []
    readonly property var first: root.tunnels.length > 0 ? root.tunnels[0] : null

    function refresh() {
        if (!reader.running)
            reader.running = true;

    }

    visible: root.tunnels.length > 0
    icon: "\u{F0582}"
    textIcon: "vpn"
    label: root.first ? root.first.name + (root.tunnels.length > 1 ? " +" + (root.tunnels.length - 1) : "") : ""
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button !== Qt.LeftButton || !root.first)
            return ;

        if (root.first.nm)
            Quickshell.execDetached(["nmcli", "connection", "down", "id", root.first.name]);
        else
            Quickshell.execDetached(["notify-send", "-a", "Quickshell", "VPN", "Stop it with: sudo wg-quick down " + root.first.device]);
        refreshSoon.restart();
    }

    // One line per tunnel: "nm|name|type|device|address".
    Process {
        id: reader

        command: ["sh", "-c", "nmcli -t -f NAME,TYPE,DEVICE connection show --active 2>/dev/null | grep -E ':(vpn|wireguard):' | while IFS=: read -r n t d; do " + "echo \"nm|$n|$t|$d|$(ip -4 -br addr show dev \"$d\" 2>/dev/null | awk '{print $3}')\"; done; " + "for d in $(ip -o link show type wireguard 2>/dev/null | awk -F': ' '{print $2}'); do " + "echo \"wg|$d|wireguard|$d|$(ip -4 -br addr show dev \"$d\" 2>/dev/null | awk '{print $3}')\"; done"]

        stdout: StdioCollector {
            onStreamFinished: {
                const seen = {
                };
                const list = [];
                for (const line of text.trim().split("\n")) {
                    const f = line.split("|");
                    if (f.length < 5 || seen[f[3] || f[1]])
                        continue;

                    seen[f[3] || f[1]] = true;
                    list.push({
                        "nm": f[0] === "nm",
                        "name": f[1],
                        "type": f[2],
                        "device": f[3],
                        "address": f[4]
                    });
                }
                root.tunnels = list;
            }
        }

    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Timer {
        id: refreshSoon

        interval: 1500
        onTriggered: root.refresh()
    }

    popout: Component {
        Column {
            spacing: 2

            Repeater {
                model: root.tunnels

                delegate: PopoutRow {
                    required property var modelData

                    name: modelData.name + "  ·  " + modelData.type
                    value: (modelData.address || "no IP") + (modelData.device ? "  " + modelData.device : "")
                }

            }

            PopoutRow {
                name: "Click"
                value: "disconnect"
                valueColor: BarColors.muted
            }

        }

    }

}
