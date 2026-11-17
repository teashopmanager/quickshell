/**
 * SwitcherService.qml
 * ------------------------------------------------------------
 * The open windows for the window switcher, most recently used first, and
 * focusing one of them.
 *
 * RESPONSIBILITY:
 * - Keeps its own most-recently-used order by following Hyprland's active
 *   window, so opening the switcher needs no hyprctl call.
 * - refresh() builds windows at once from Hyprland.toplevels in that order.
 * - Each window gets an icon from its .desktop file and its Wayland toplevel
 *   for the Previews style.
 * - focus(address) focuses a window, switching workspace if needed.
 *
 * HOW TO MODIFY:
 * - SHOW SPECIAL WORKSPACES TOO: set includeSpecial to true.
 * - CHANGE THE FALLBACK ICON: fallbackIcon.
 *
 * NOTE:
 * - The order starts from hyprctl clients (focusHistoryID) once at startup.
 * - Hyprland 0.56 takes Lua in dispatch, so focus() runs hl.dsp.focus through
 *   hyprctl; a failed dispatch shows a notification.
 * - Windows are plain objects: address, title, appClass, workspace, icon, toplevel.
 */

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Scope {
    id: root

    property bool includeSpecial: false
    property string fallbackIcon: "application-x-executable"
    property var windows: []
    // Kept for Switcher.qml; refresh() is synchronous now, so this stays true.
    readonly property bool ready: true
    // Normalized addresses, most recently focused first.
    property var recent: []

    signal loaded()

    function refresh() {
        root.windows = root.build();
        root.loaded();
    }

    function focus(address) {
        if (!address)
            return ;

        root.dispatch("hl.dsp.focus({ window = \"address:0x" + root.normalize(address) + "\" })");
    }

    // Runs Lua through hyprctl (Hyprland 0.56 dispatch takes Lua); errors become notifications.
    function dispatch(lua) {
        const proc = dispatcher.createObject(root, {
            "command": ["hyprctl", "dispatch", lua]
        });
        proc.running = true;
    }

    // "0x55aa..." and "55aa..." both become "55aa...".
    function normalize(address) {
        return String(address ?? "").toLowerCase().replace(/^0x/, "");
    }

    function touch(address) {
        const key = root.normalize(address);
        if (key === "")
            return ;

        root.recent = [key].concat(root.recent.filter((other) => {
            return other !== key;
        })).slice(0, 200);
    }

    // Same lookup as the app launcher: .desktop icon, absolute paths as-is.
    function iconFor(appClass) {
        try {
            const entry = appClass ? DesktopEntries.heuristicLookup(appClass) : null;
            const icon = String(entry?.icon ?? "");
            if (icon.startsWith("/"))
                return "file://" + icon;

            return Quickshell.iconPath(icon || appClass || root.fallbackIcon, root.fallbackIcon);
        } catch (error) {
            return Quickshell.iconPath(root.fallbackIcon);
        }
    }

    function rank(address) {
        const index = root.recent.indexOf(root.normalize(address));
        return index === -1 ? root.recent.length : index;
    }

    function build() {
        const result = [];
        const list = Hyprland.toplevels.values;
        for (let i = 0; i < list.length; i++) {
            const toplevel = list[i];
            try {
                // Special workspaces have negative ids; an unknown workspace is kept.
                const workspaceId = toplevel.workspace?.id ?? 0;
                if (!root.includeSpecial && workspaceId < 0)
                    continue;

                const appClass = toplevel.wayland?.appId || toplevel.lastIpcObject?.class || "";
                result.push({
                    "address": toplevel.address,
                    "title": toplevel.title || toplevel.wayland?.title || appClass,
                    "appClass": appClass,
                    "workspace": toplevel.workspace?.name ?? "",
                    "icon": root.iconFor(appClass),
                    "toplevel": toplevel
                });
            } catch (error) {
                console.warn("SwitcherService: skipped a window:", error);
            }
        }
        return result.sort((a, b) => {
            return root.rank(a.address) - root.rank(b.address);
        });
    }

    function seedFrom(text) {
        try {
            root.recent = JSON.parse(text).sort((a, b) => {
                return a.focusHistoryID - b.focusHistoryID;
            }).map((client) => {
                return root.normalize(client.address);
            });
        } catch (error) {
            console.warn("SwitcherService: could not read hyprctl clients:", error);
        }
        root.touch(Hyprland.activeToplevel?.address);
    }

    Component.onCompleted: seed.running = true

    Connections {
        function onActiveToplevelChanged() {
            root.touch(Hyprland.activeToplevel?.address);
        }

        target: Hyprland
    }

    // Reads the focus history once at startup.
    Process {
        id: seed

        command: ["hyprctl", "clients", "-j"]

        stdout: StdioCollector {
            id: seedOut

            onStreamFinished: root.seedFrom(seedOut.text)
        }

    }

    // One hyprctl dispatch per call; errors go to the log and a notification.
    Component {
        id: dispatcher

        Process {
            id: proc

            onExited: proc.destroy()

            stderr: StdioCollector {
                id: dispatchErr

                onStreamFinished: {
                    if (dispatchErr.text.trim() === "")
                        return ;

                    console.warn("SwitcherService: hyprctl dispatch failed:", dispatchErr.text);
                    Quickshell.execDetached(["notify-send", "Switcher", dispatchErr.text.trim()]);
                }
            }

            stdout: StdioCollector {
                id: dispatchOut

                onStreamFinished: {
                    const answer = dispatchOut.text.trim();
                    if (answer !== "" && answer !== "ok") {
                        console.warn("SwitcherService: hyprctl dispatch answered:", answer);
                        Quickshell.execDetached(["notify-send", "Switcher", answer]);
                    }
                }
            }

        }

    }

}
