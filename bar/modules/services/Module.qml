import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * services/Module.qml
 * ------------------------------------------------------------
 * services: whether the services you develop against run (postgresql, ...), and start or stop them.
 *
 *   left click   one service: start / stop it; several: nothing (use the card)
 *   right click  Plugin settings › Services (which services)
 *   hover        card with each service, on or off, and a start / stop button
 * Checks every 10 seconds (systemctl show). Services that don't exist
 * on this computer are left out.
 * Variants (edit mode): Names (postgresql ●), Count (1/2).
 *
 * HOW TO MODIFY:
 *   Which services: Control Menu › Style › Bar › Plugin settings ›
 *   Services ("devServices" in state/bar.json; default ["postgresql"]).
 *   Starting / stopping uses "sudo -n systemctl start|stop <name>.service",
 *   so it needs a sudoers rule; Plugin settings › Services › Copy sudoers
 *   command puts the command that creates it on your clipboard.
 *
 * NOTE: errors (no sudoers rule) go to notify-send.
 *
 * Category: Development (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "purple"
    // Edit mode › Settings and right click open these (Control Menu).
    settingsRoute: "style.bar.plugin-settings.services"
    menuRoute: settingsRoute
    menuButton: Qt.RightButton
    // "postgresql" -> "postgresql.service".
    readonly property var units: BarStyle.devServices.map((name) => {
        return name.includes(".") ? name : name + ".service";
    })
    // [{unit, name, active}] for the services that exist.
    property var services: []
    readonly property int activeCount: root.services.filter((s) => {
        return s.active;
    }).length

    // Starts a stopped service, stops a running one.
    function toggle(service) {
        if (switcher.running)
            return ;

        switcher.command = ["sudo", "-n", "systemctl", service.active ? "stop" : "start", service.unit];
        switcher.running = true;
    }

    // Blocks of "Id=..., LoadState=..., ActiveState=..." split by empty lines.
    function parse(text) {
        const list = [];
        for (const block of text.split("\n\n")) {
            const values = {
            };
            for (const line of block.split("\n")) {
                const at = line.indexOf("=");
                if (at > 0)
                    values[line.slice(0, at)] = line.slice(at + 1);

            }
            if (!values.Id || values.LoadState === "not-found")
                continue;

            list.push({
                "unit": values.Id,
                "name": values.Id.replace(/\.service$/, ""),
                "active": values.ActiveState === "active"
            });
        }
        root.services = list;
    }

    variants: ["names", "count"]
    visible: root.services.length > 0
    icon: "\u{F01BC}"
    iconColor: root.activeCount > 0 ? tintColor : BarColors.muted
    textIcon: "svc"
    label: root.variant === "count" || root.services.length > 2 ? root.activeCount + "/" + root.services.length : root.services.map((s) => {
        return s.name + (s.active ? " ●" : " ○");
    }).join("  ")
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton && root.services.length === 1)
            root.toggle(root.services[0]);

    }

    Process {
        id: reader

        command: ["systemctl", "show", "-p", "Id", "-p", "LoadState", "-p", "ActiveState"].concat(root.units)

        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }

    }

    Process {
        id: switcher

        onExited: refreshSoon.restart()

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "")
                    Quickshell.execDetached(["notify-send", "-a", "Quickshell", "Services", text.trim().includes("password") ? "Needs a sudoers rule: Plugin settings › Services › Copy sudoers command" : text.trim()]);

            }
        }

    }

    Timer {
        interval: 10000
        running: root.units.length > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!reader.running)
                reader.running = true;

        }
    }

    Timer {
        id: refreshSoon

        interval: 800
        onTriggered: reader.running = true
    }

    popout: Component {
        Column {
            spacing: 2

            Repeater {
                model: root.services

                delegate: ServiceRow {
                    onToggled: (service) => {
                        return root.toggle(service);
                    }
                }

            }

        }

    }

}
