import QtQuick
import Quickshell
import Quickshell.Io
import "../../../appearance"
import "../.."
import "../../components"
/**
 * ports/Module.qml
 * ------------------------------------------------------------
 * ports: the local servers that are listening, e.g. postgres on 5432 or vite on 5173.
 *
 *   left click   open the first web server in the browser
 *   hover        card with every port, its program and address; click a
 *                row to open it in the browser, right click a row to hide
 *                that port
 * Hidden when nothing listens. Checks every 10 seconds (ss).
 * Variants (edit mode): Ports (:5432 :5173), Count (2).
 *
 * HOW TO MODIFY:
 *   Your hidden ports: Control Menu › Style › Bar › Plugin settings › Ports
 *   ("portsHidden" in state/bar.json; default 9222, Brave's DevTools port).
 *   ignored: system ports never shown (DNS, LLMNR, CUPS, mDNS, ...).
 *   maxPort: higher ports are random ones that apps open, so they are
 *   left out.
 *   known: names for ports whose program can't be seen (another user's,
 *   like postgres).
 *
 * Category: Development (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Edit mode › Settings opens these (Control Menu).
    settingsRoute: "style.bar.plugin-settings.ports"
    // Own color in colored looks (edit mode can change it).
    tint: "blue"
    // System services: DNS (53), chrony (323), CUPS (631), mDNS (5353) and
    // LLMNR (5355, systemd-resolved).
    readonly property var ignored: [53, 323, 631, 5353, 5355]
    readonly property int maxPort: 32767
    readonly property var known: ({
        "3000": "node",
        "3306": "mysql",
        "4200": "angular",
        "5000": "flask",
        "5173": "vite",
        "5432": "postgres",
        "6379": "redis",
        "8000": "python",
        "8080": "http",
        "8081": "http",
        "9222": "devtools",
        "9000": "php",
        "11434": "ollama",
        "27017": "mongodb"
    })
    // Ports that are not web servers (left click skips them).
    readonly property var notWeb: [22, 3306, 5432, 6379, 9222, 11434, 27017]
    // Listening ports: [{port, program, address}], sorted by port.
    property var ports: []
    readonly property var firstWeb: root.ports.find((p) => {
        return !root.notWeb.includes(p.port);
    }) ?? null

    // Hides a port from now on (Plugin settings › Ports shows it again).
    function hide(port) {
        Appearance.setValue("bar", "portsHidden", BarStyle.portsHidden.concat([port]));
        root.ports = root.ports.filter((p) => {
            return p.port !== port;
        });
    }

    function open(port) {
        Quickshell.execDetached(["xdg-open", "http://localhost:" + port]);
    }

    // "LISTEN 0 4096 127.0.0.1:5432 0.0.0.0:* users:(("postgres",pid=1,fd=5))"
    function parse(text) {
        const found = {
        };
        for (const line of text.split("\n")) {
            const f = line.trim().split(/\s+/);
            if (f.length < 5)
                continue;

            const address = f[3];
            const port = parseInt(address.slice(address.lastIndexOf(":") + 1));
            if (!port || port > root.maxPort || root.ignored.includes(port) || BarStyle.portsHidden.includes(port))
                continue;

            // "node-MainThread" -> "node".
            const program = (((line.match(/users:\(\("([^"]+)"/) || [])[1]) || root.known[String(port)] || "").replace(/-MainThread$/, "");
            if (!found[port] || (!found[port].program && program))
                found[port] = {
                "port": port,
                "program": program,
                "address": address.replace(/:\d+$/, "")
            };

        }
        root.ports = Object.values(found).sort((a, b) => {
            return a.port - b.port;
        });
    }

    variants: ["ports", "count"]
    visible: root.ports.length > 0
    icon: "\u{F0318}"
    textIcon: "prt"
    label: root.variant === "count" ? String(root.ports.length) : root.ports.slice(0, 3).map((p) => {
        return ":" + p.port;
    }).join(" ") + (root.ports.length > 3 ? " +" + (root.ports.length - 3) : "")
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton && root.firstWeb)
            root.open(root.firstWeb.port);

    }

    Process {
        id: reader

        command: ["ss", "-Htlnp"]

        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }

    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!reader.running)
                reader.running = true;

        }
    }

    popout: Component {
        Column {
            spacing: 1

            Repeater {
                model: root.ports

                delegate: Rectangle {
                    id: row

                    required property var modelData

                    width: 240
                    height: 22
                    radius: 5
                    color: rowMouse.containsMouse ? BarColors.hover : "transparent"

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        text: ":" + row.modelData.port
                        color: BarColors.foreground
                        font.family: BarStyle.font
                        font.pixelSize: BarStyle.fontSize - 1
                        font.bold: true
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        text: (row.modelData.program || "?") + "  ·  " + row.modelData.address
                        color: BarColors.muted
                        font.family: BarStyle.font
                        font.pixelSize: BarStyle.fontSize - 2
                    }

                    MouseArea {
                        id: rowMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: (mouse) => {
                            if (mouse.button === Qt.RightButton)
                                root.hide(row.modelData.port);
                            else
                                root.open(row.modelData.port);
                        }
                    }

                }

            }

        }

    }

}
