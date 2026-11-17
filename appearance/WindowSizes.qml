/**
 * WindowSizes.qml
 * ------------------------------------------------------------
 * Provides the size of every popup and window. Values come from "popups" in
 * state/appearance.json and update live when that file is saved.
 *
 * HOW TO MODIFY:
 * - Edit the "popups" section in state/appearance.json, e.g.
 *   "appLauncher": { "width": 520, "height": 440 }
 * - Change the defaults below for windows missing in the file.
 * - To extend it:
 *     1. Add a pair of properties, e.g.
 *        readonly property int systemWidth: size("system", "width", 560)
 *     2. Use it in the window:
 *        contentWidth: Style.WindowSizes.systemWidth
 *     3. Optionally add "system": { … } to appearance.json.
 *
 * NOTE:
 * - Sizes are in pixels and exclude the window shadow.
 * - Valid range is 300–1400 wide and 200–1100 high.
 */

import "." as ThemeModule
import QtQuick
import Quickshell
pragma Singleton

Singleton {
    id: root

    // Window sizes from appearance.json.
    readonly property var popups: ThemeModule.Appearance.popups
    // Control Menu (features/controlmenu/ControlMenu.qml).
    readonly property int controlMenuWidth: size("controlMenu", "width", 450)
    readonly property int controlMenuHeight: size("controlMenu", "height", 580)
    // App Launcher (features/applauncher/AppLauncher.qml).
    readonly property int appLauncherWidth: size("appLauncher", "width", 520)
    readonly property int appLauncherHeight: size("appLauncher", "height", 440)
    // Clipboard (features/clipboard/Clipboard.qml).
    readonly property int clipboardWidth: size("clipboard", "width", 720)
    readonly property int clipboardHeight: size("clipboard", "height", 450)
    // Control Menu › Learn › Keybindings.
    readonly property int keybindsWidth: size("keybinds", "width", 900)
    readonly property int keybindsHeight: size("keybinds", "height", 640)
    // Control Menu › Setup. "setup" sets all three windows;
    // "audio", "wifi" or "bluetooth" override one of them.
    readonly property int setupWidth: size("setup", "width", 560)
    readonly property int setupHeight: size("setup", "height", 640)
    readonly property int audioWidth: size("audio", "width", setupWidth)
    readonly property int audioHeight: size("audio", "height", setupHeight)
    readonly property int wifiWidth: size("wifi", "width", setupWidth)
    readonly property int wifiHeight: size("wifi", "height", setupHeight)
    readonly property int bluetoothWidth: size("bluetooth", "width", setupWidth)
    readonly property int bluetoothHeight: size("bluetooth", "height", setupHeight)
    // Control Menu › Trigger › Notifications (the Notification Center).
    readonly property int notificationCenterWidth: size("notificationCenter", "width", 560)
    readonly property int notificationCenterHeight: size("notificationCenter", "height", 640)

    // Returns a size from appearance.json, otherwise the fallback.
    function size(name, dimension, fallback) {
        const entry = root.popups[name];
        const value = entry ? entry[dimension] : undefined;
        const maximum = dimension === "width" ? 1400 : 1100;
        const minimum = dimension === "width" ? 300 : 200;
        return Number.isInteger(value) && value >= minimum && value <= maximum ? value : fallback;
    }

}
