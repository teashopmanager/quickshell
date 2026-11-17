/**
 * shell.qml
 * ------------------------------------------------------------
 * Entry point for the Quickshell configuration.
 *
 * HOW TO MODIFY:
 * - Add other top-level components when needed.
 * - Add visibility connections for new popups.
 * - Keep module-specific logic inside each module.
 */

import "./features/applauncher" as AppLauncherModule
import "./features/clipboard" as ClipboardModule
import "./features/controlmenu" as ControlMenu
import "./features/pokemon" as PokemonModule
import "./features/switcher" as SwitcherModule
import QtQuick
import Quickshell
import "bar" as BarModule
import "features/livewallpaper" as LiveWallpaperModule
import "features/notifications" as Notifications
import "lock" as Lock
import "services" as Services
import "terminal" as Terminal
import "features/sysmon" as SysmonModule
import "features/git" as GitModule

ShellRoot {
    GitModule.GitProjects {
    }

    SysmonModule.SystemMonitor {
    }

    BarModule.Bar {
        id: bar
    }

    Terminal.KittyTheme {
    }

    Lock.Lock {
        id: lock
    }

    // Standalone application launcher.
    AppLauncherModule.AppLauncher {
        id: appLauncher
    }

    // Clipboard history popup.
    ClipboardModule.Clipboard {
        id: clipboard
    }

    ControlMenu.ControlMenu {
        id: controlmenu
    }

    Notifications.NotificationPopups {
    }

    LiveWallpaperModule.LiveWallpaper {
    }

    // Alt+Tab window switcher (IPC "switcher", keys in keybinds.lua).
    SwitcherModule.Switcher {
        id: switcher
    }

    // Who's That Pokemon game popup.
    PokemonModule.PokemonPopup {
        id: pokemon
    }

}
