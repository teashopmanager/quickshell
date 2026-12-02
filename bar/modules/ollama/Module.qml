import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * ollama/Module.qml
 * ------------------------------------------------------------
 * ollama: whether a local AI model is loaded in Ollama, and how much memory it takes.
 *
 *   left click   unload the models now (frees the memory)
 *   hover        card with each model, its size and when Ollama unloads it
 * Hidden when Ollama isn't running. Asks Ollama every 10 seconds.
 * Variants (edit mode): Model (llama3 6.1G), Icon only.
 *
 * HOW TO MODIFY:
 *   url: where Ollama answers (default http://localhost:11434).
 *
 * Category: Development (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "purple"
    readonly property string url: "http://localhost:11434"
    // Ollama answers.
    property bool up: false
    // Loaded models: [{name, bytes, until}].
    property var models: []

    // 6543210000 -> "6.1G".
    function size(bytes) {
        return bytes >= 1e9 ? (bytes / 1073741824).toFixed(1) + "G" : Math.round(bytes / 1048576) + "M";
    }

    // "llama3:latest" -> "llama3".
    function short(name) {
        return name.replace(/:latest$/, "");
    }

    function unload() {
        for (const model of root.models)
            Quickshell.execDetached(["curl", "-s", "-m", "5", root.url + "/api/generate", "-d", JSON.stringify({
            "model": model.name,
            "keep_alive": 0
        })]);
        refreshSoon.restart();
    }

    variants: ["model", "icon"]
    variantLabels: ({
        "icon": "Icon only"
    })
    visible: root.up
    icon: "\u{F09D1}"
    iconColor: root.models.length > 0 ? tintColor : BarColors.muted
    textIcon: "ai"
    label: root.variant === "icon" || root.models.length === 0 ? "" : root.short(root.models[0].name) + " " + root.size(root.models[0].bytes) + (root.models.length > 1 ? " +" + (root.models.length - 1) : "")
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton && root.models.length > 0)
            root.unload();

    }

    Process {
        id: reader

        command: ["curl", "-s", "-m", "2", root.url + "/api/ps"]
        onExited: (code) => {
            if (code !== 0) {
                root.up = false;
                root.models = [];
            }
        }

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    root.up = true;
                    root.models = (data.models || []).map((m) => {
                        return {
                            "name": m.name || m.model || "?",
                            "bytes": m.size_vram || m.size || 0,
                            "until": m.expires_at || ""
                        };
                    });
                } catch (error) {
                    root.up = false;
                    root.models = [];
                }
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

    Timer {
        id: refreshSoon

        interval: 1500
        onTriggered: reader.running = true
    }

    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                visible: root.models.length === 0
                name: "Ollama"
                value: "running, no model loaded"
            }

            Repeater {
                model: root.models

                delegate: PopoutRow {
                    required property var modelData

                    name: root.short(modelData.name)
                    value: root.size(modelData.bytes) + (modelData.until ? "  ·  until " + Qt.formatTime(new Date(modelData.until), "HH:mm") : "")
                }

            }

            PopoutRow {
                visible: root.models.length > 0
                name: "Click"
                value: "unload now"
                valueColor: BarColors.muted
            }

        }

    }

}
