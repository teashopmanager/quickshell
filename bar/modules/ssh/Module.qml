import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * ssh/Module.qml
 * ------------------------------------------------------------
 * ssh: your open SSH connections, e.g. to KTH's servers.
 *
 *   hover  card with each host and how long it has been open
 * Hidden when you are not connected. Checks every 10 seconds (pgrep).
 * Variants (edit mode): Count (2), Host (the first host's name).
 *
 * HOW TO MODIFY:
 *   withValue: ssh options followed by a value, skipped when the host is
 *   looked for in "ssh -p 2222 -i key user@host".
 *
 * Category: Development (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "teal"
    readonly property var withValue: ["-b", "-c", "-D", "-E", "-e", "-F", "-I", "-i", "-J", "-L", "-l", "-m", "-O", "-o", "-p", "-Q", "-R", "-S", "-W", "-w"]
    // Open connections: [{pid, host, since (s)}].
    property var sessions: []

    // "ssh -p 2222 -i ~/.ssh/kth user@student.kth.se" -> "user@student.kth.se".
    function hostOf(args) {
        for (let i = 0; i < args.length; i++) {
            const a = args[i];
            if (root.withValue.includes(a)) {
                i++;
                continue;
            }
            if (!a.startsWith("-"))
                return a;

        }
        return "";
    }

    variants: ["count", "host"]
    visible: root.sessions.length > 0
    icon: "\u{F08C0}"
    textIcon: "ssh"
    label: root.variant === "host" && root.sessions.length > 0 ? root.sessions[0].host + (root.sessions.length > 1 ? " +" + (root.sessions.length - 1) : "") : String(root.sessions.length)

    // "pid seconds ssh args..." for every running ssh.
    Process {
        id: reader

        command: ["sh", "-c", "for p in $(pgrep -x ssh); do printf '%s %s %s\\n' \"$p\" \"$(ps -o etimes= -p \"$p\" | tr -d ' ')\" \"$(tr '\\0' ' ' < /proc/$p/cmdline)\"; done"]

        stdout: StdioCollector {
            onStreamFinished: {
                root.sessions = text.trim().split("\n").filter((line) => {
                    return line.trim() !== "";
                }).map((line) => {
                    const f = line.trim().split(/\s+/);
                    return {
                        "pid": f[0],
                        "since": parseInt(f[1]) || 0,
                        "host": root.hostOf(f.slice(3))
                    };
                }).filter((s) => {
                    return s.host !== "";
                });
            }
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
            spacing: 2

            Repeater {
                model: root.sessions

                delegate: PopoutRow {
                    required property var modelData

                    name: modelData.host
                    value: modelData.since >= 3600 ? Math.floor(modelData.since / 3600) + " h " + Math.floor(modelData.since % 3600 / 60) + " min" : Math.floor(modelData.since / 60) + " min"
                }

            }

        }

    }

}
