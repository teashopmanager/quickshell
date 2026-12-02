import "../.."
import "../../components"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

/**
 * language/Module.qml
 * ------------------------------------------------------------
 * The active keyboard layout (SV / EN / ...). Click to switch layout.
 * Compact: the short code takes the icon's place, since the name is hidden.
 * ADD A LANGUAGE: add its name (as Hyprland reports it) to codes.
 *
 * Category: Desktop (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "purple"
    property string layout: ""
    // Start of the layout name -> short code. Variants like "Swedish (Dvorak)"
    // or "English (UK)" match by their first word.
    readonly property var codes: ({
        "swedish": "SV",
        "english": "EN",
        "german": "DE",
        "french": "FR",
        "spanish": "ES",
        "norwegian": "NO",
        "danish": "DA",
        "finnish": "FI",
        "italian": "IT",
        "dutch": "NL",
        "polish": "PL",
        "portuguese": "PT",
        "russian": "RU",
        "japanese": "JA",
        "korean": "KO",
        "chinese": "ZH"
    })

    // "Swedish" -> "SV", "English (US)" -> "EN", unknown -> first two letters.
    function shortLayout(name) {
        const first = String(name || "").toLowerCase().split(/[\s(]/)[0];
        return root.codes[first] ?? String(name || "").slice(0, 2).toUpperCase();
    }

    // Short word instead of the icon in text styles (Terminal).
    textIcon: "kb"
    // Compact: no glyph, the code is shown as the label instead, so it
    // gets the same font and size as the other modules' text.
    icon: BarStyle.compact ? "" : "󰌌"
    label: root.shortLayout(root.layout)
    alwaysLabel: BarStyle.compact
    iconColor: tintColor
    clickable: true
    onClicked: Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"])

    // Updates as soon as Hyprland switches layout.
    Connections {
        function onRawEvent(event) {
            if (event.name !== "activelayout")
                return ;

            // data is "keyboard name,Layout name"
            root.layout = event.data.slice(event.data.indexOf(",") + 1);
        }

        target: Hyprland
    }

    // Reads the layout once at start.
    Process {
        running: true
        command: ["hyprctl", "devices", "-j"]

        stdout: StdioCollector {
            onStreamFinished: {
                const keyboards = JSON.parse(text).keyboards ?? [];
                const main = keyboards.find((keyboard) => {
                    return keyboard.main;
                }) ?? keyboards[0];
                if (main)
                    root.layout = main.active_keymap;

            }
        }

    }

}
