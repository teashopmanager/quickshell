/**
 * FontManager.qml
 * ------------------------------------------------------------
 * Manages the font family used across Quickshell. Tracks the selected font,
 * lists the installed fonts and saves the selection in state/appearance.json
 * (typography.fontFamily).
 *
 * HOW TO MODIFY:
 * - Change typography.fontFamily in state/appearance.json, or use
 *   Control Menu › Style › Font.
 * - Change the fallback font in defaults in Appearance.qml.
 * - Add a pattern to hiddenPatterns to hide a font from the list.
 * - Use setFont(name) to switch fonts.
 *
 * NOTE:
 * - This is a shared singleton used throughout Quickshell.
 * - Theme.fontFamily reads currentFont, so every component follows.
 * - fonts lists every installed font family, except emoji fonts,
 *   symbol fonts and duplicate Nerd Font variants.
 * - Only Quickshell changes font; terminal and Hyprland are separate.
 * - Appearance.qml owns the file; this file asks it to save.
 */

import "." as ThemeModule
import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    // Defines the fallback font when no saved font exists.
    readonly property string defaultFont: ThemeModule.Appearance.defaults.fontFamily
    // The font saved in state/appearance.json.
    readonly property string currentFont: ThemeModule.Appearance.fontFamily
    // Fonts hidden from the list: Nerd Font Mono and Propo variants,
    // JetBrains without ligatures, every Meslo except MesloLGS,
    // and symbol fonts that cannot show normal text.
    readonly property var hiddenPatterns: [/ Nerd Font (Mono|Propo)$/, /^JetBrainsMonoNL /, /^MesloLG(?!S Nerd)/, /^(D050000L|Standard Symbols PS)$/]
    // Installed font families, sorted by name.
    property var fonts: []

    // Activates and saves a font.
    function setFont(name) {
        const font = String(name || "").trim();
        if (font === "" || font === root.currentFont)
            return ;

        ThemeModule.Appearance.setValue("typography", "fontFamily", font);
    }

    // Restores the default font and saves the selection.
    function resetFont() {
        setFont(defaultFont);
    }

    // Reloads the list of installed fonts.
    function refresh() {
        if (!listProcess.running)
            listProcess.running = true;

    }

    Component.onCompleted: root.refresh()

    // Lists every installed font family, without emoji fonts.
    Process {
        id: listProcess

        command: ["sh", "-c", "fc-list : -f '%{family[0]}\\n' | grep -vi emoji | sort -u"]

        stdout: StdioCollector {
            onStreamFinished: {
                root.fonts = text.split("\n").map((line) => {
                    return line.trim();
                }).filter((line) => {
                    return line !== "" && !root.hiddenPatterns.some((pattern) => {
                        return pattern.test(line);
                    });
                });
            }
        }

    }

}
