/**
 * Setup.qml
 * ------------------------------------------------------------
 * Control Menu module for system setup, like Omarchy's Setup.
 *
 * HOW TO MODIFY:
 * - Add a row to rows for a new setup entry.
 * - Change the windows in setup/AudioWindow.qml,
 *   setup/WifiWindow.qml and setup/BluetoothWindow.qml.
 * - Change Keyboard, Mouse, Power and Default apps in setup/Keyboard.qml,
 *   setup/Mouse.qml, setup/Power.qml and setup/DefaultApps.qml;
 *   Display in setup/Display.qml.
 * - Change Date & Time in setup/DateTime.qml.
 * - Add config folders in setup/Config.qml (folders).
 *
 * NOTE:
 * - The module is self-contained: its windows live in setup/.
 * - A row can be another module object (like Config); its own
 *   rows then become a deeper submenu.
 * - Going back from a window reopens the Control Menu at Setup
 *   through IPC, so this module does not depend on ControlMenuService.
 * - Input and System have group: true: search and routes look through
 *   them, so "setup.keyboard" and "setup.date-&-time" still work.
 * - Power (setup/Power.qml) holds the idle times, the lid and Battery, so
 *   its routes are setup.power.lock-after, setup.power.battery, ...
 * - Bar editing and plugins live in Style › Bar (plugins/).
 * - refresh() is called by the Control Menu before it opens.
 */

import "./setup" as SetupParts
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // Glyph shown in the entry's icon box.
    property string icon: "󰘮"
    // Main text of the entry and the submenu title.
    property string label: "Setup"
    // Icon color, a theme color name (see Theme.named()).
    property string tint: "cyan"
    // Secondary text below the label.
    property string description: "Wi-Fi, Bluetooth, audio, display, input, power and system"
    // Extra words that make the entry show up in search.
    property var keywords: ["settings", "config", "system", "inställningar"]
    // Rows shown in the Setup submenu.
    property var rows: [{
        "icon": "󰕾",
        "label": "Audio",
        "description": "Volume, devices and applications",
        "keywords": ["sound", "volume", "speaker", "microphone", "ljud", "volym"],
        "action": () => {
            return audioWindow.open();
        }
    }, {
        "icon": "󰖩",
        "label": "Wi-Fi",
        "description": "Networks, passwords and saved profiles",
        "keywords": ["wifi", "network", "internet", "wlan", "nmcli", "nätverk"],
        "action": () => {
            return wifiWindow.open();
        }
    }, {
        "icon": "󰂯",
        "label": "Bluetooth",
        "description": "Devices, pairing and scanning",
        "keywords": ["bluetooth", "headphones", "pair", "hörlurar"],
        "action": () => {
            return bluetoothWindow.open();
        }
    }, displayModule, {
        "icon": "\u{F030C}",
        "label": "Input",
        "description": "Keyboard layouts, mouse and touchpad",
        "keywords": ["input", "keyboard", "mouse", "touchpad", "tangentbord", "mus"],
        "group": true,
        "rows": [keyboardModule, mouseModule]
    }, powerModule, {
        "icon": "\u{F0493}",
        "label": "System",
        "description": "Date and time, default apps and config folders",
        "keywords": ["system", "date", "time", "default", "apps", "config"],
        "group": true,
        "rows": [dateTimeModule, defaultAppsModule, configModule]
    }, {
        "icon": "\u{F034E}",
        "label": "Location",
        "description": "Where the weather is for",
        "keywords": ["weather", "place", "city", "plats", "ort", "kommun", "väder"],
        "action": () => {
            return locationWindow.open();
        }
    }]

    // Reopens the Control Menu at the Setup submenu.
    function openControlMenu() {
        ipcProcess.command = ["qs", "ipc", "call", "controlmenu", "openAt", "setup"];
        ipcProcess.startDetached();
    }

    // Lets nested modules update their state before the menu shows.
    function refresh() {
        [displayModule, keyboardModule, mouseModule, powerModule, defaultAppsModule, dateTimeModule].forEach((module) => {
            module.refresh();
        });
    }

    // Display, shown as a submenu inside Setup.
    SetupParts.Display {
        id: displayModule
    }

    // Mouse & touchpad, Power and Default apps, shown as submenus inside Setup.
    SetupParts.Mouse {
        id: mouseModule
    }

    SetupParts.Power {
        id: powerModule
    }

    SetupParts.DefaultApps {
        id: defaultAppsModule
    }

    // Keyboard layouts, shown as a submenu inside Setup.
    SetupParts.Keyboard {
        id: keyboardModule
    }

    // Date & Time, shown as a submenu inside Setup.
    SetupParts.DateTime {
        id: dateTimeModule
    }

    // Config folders (Hyprland, Quickshell), shown as a submenu inside Setup.
    SetupParts.Config {
        id: configModule
    }

    // The windows owned by this module.
    SetupParts.AudioWindow {
        id: audioWindow

        onBackRequested: root.openControlMenu()
    }

    SetupParts.WifiWindow {
        id: wifiWindow

        onBackRequested: root.openControlMenu()
    }

    SetupParts.BluetoothWindow {
        id: bluetoothWindow

        onBackRequested: root.openControlMenu()
    }

    SetupParts.LocationWindow {
        id: locationWindow

        onBackRequested: Quickshell.execDetached(["qs", "ipc", "call", "controlmenu", "openAt", "setup"])
    }

    // Sends the IPC call to the Control Menu.
    Process {
        id: ipcProcess
    }

}
