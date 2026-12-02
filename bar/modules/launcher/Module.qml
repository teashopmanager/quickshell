import "../.."
import "../../components"
import QtQuick
import Quickshell

/**
 * launcher/Module.qml
 * ------------------------------------------------------------
 * launcher: an Arch logo that opens the App Launcher.
 *   left click   App Launcher
 *   right click  Control Menu
 * Change the glyph in icon to use another logo.
 *
 * Category: Desktop (groups it in edit mode's Add plugin list)
 */
BarModule {
    // Own color in colored looks (edit mode can change it).
    tint: "accent"
    // Folder of the shell, for the IPC calls.
    readonly property string config: Quickshell.env("HOME") + "/.config/quickshell"

    icon: "\u{F08C7}"
    textIcon: "app"
    iconColor: tintColor
    clickable: true
    onClicked: (mouse) => {
        const target = mouse.button === Qt.RightButton ? "launcher" : "controlmenu";
        Quickshell.execDetached(["qs", "ipc", "-p", config, "call", target, "toggle"]);
    }
}
