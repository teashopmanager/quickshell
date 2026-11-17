/**
 * Switcher.qml
 * ------------------------------------------------------------
 * Alt+Tab window switcher. Hold Alt and press Tab to step through your
 * windows, most recently used first; release Alt to switch.
 *
 * RESPONSIBILITY:
 * - Global shortcuts quickshell:switcherNext, switcherPrev, switcherCancel
 *   (bound in keybinds.lua) and IPC "switcher" with the same actions for testing.
 * - The first next selects the previous window; a quick Alt+Tab switches
 *   without showing anything, the popup appears after showDelay ms.
 * - Shows the style chosen in Style › Switcher (Styles.js).
 *
 * HOW TO MODIFY:
 * - ADD A STYLE: see Styles.js.
 * - CHANGE WHEN THE POPUP APPEARS: showDelay in state/switcher.json (ms).
 * - CHANGE THE KEYS: the switcher submap in ~/.config/hypr/config/keybinds.lua.
 * - CHECK THE ALT KEY MORE OR LESS OFTEN: releasePollInterval (ms).
 *
 * NOTE:
 * - Keys never reach this window (keyboard focus None): Hyprland's switcher
 *   submap catches Tab, the arrows and Esc.
 * - Hyprland ignores an Alt release right after Alt+Tab (a modifier release
 *   bind only fires when Alt was tapped alone), so while switching this asks
 *   Hyprland every releasePollInterval ms whether Alt_L is still down; when
 *   it isn't, Hyprland fires quickshell:switcherCommit. A fast tap is caught
 *   by the first check.
 * - Global shortcuts reach the shell directly; qs ipc call would start a new
 *   process for every key press and feel slow.
 * - The style is only created while switching, so unused styles cost
 *   nothing and Previews only captures windows while you switch.
 * - Uses its own SwitcherWindow (no open or close animation), not ui/CenteredPopup.
 * - A click on a window switches to it and leaves the submap.
 */

import "../../appearance" as Style
import "./Styles.js" as Styles
import "./styles" as SwitcherStyles
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root

    readonly property var settings: Style.Appearance.data?.switcher ?? ({})
    readonly property string styleId: Styles.find(root.settings.style ?? "").id
    readonly property int showDelay: root.settings.showDelay ?? 100
    property int releasePollInterval: 80
    // True from the first next until commit or cancel.
    property bool active: false
    property int selectedIndex: 0
    // Steps and a commit that arrive before the window list has loaded.
    property int pendingSteps: 0
    property bool pendingCommit: false
    readonly property var windows: service.windows
    readonly property var styleComponents: ({
        "icons": iconsStyle,
        "previews": previewsStyle,
        "list": listStyle
    })

    function step(direction) {
        if (!root.active) {
            root.active = true;
            root.selectedIndex = 0;
            root.pendingSteps = direction;
            root.pendingCommit = false;
            service.refresh();
            showTimer.restart();
            return ;
        }
        if (!service.ready)
            root.pendingSteps += direction;
        else
            root.move(direction);
    }

    // Wraps around in both directions.
    function move(direction) {
        const count = root.windows.length;
        if (count === 0)
            return ;

        root.selectedIndex = ((root.selectedIndex + direction) % count + count) % count;
    }

    function commit() {
        if (!root.active)
            return ;

        if (!service.ready) {
            root.pendingCommit = true;
            commitTimeout.restart();
            return ;
        }
        const index = root.selectedIndex;
        const target = root.windows[index];
        root.finish();
        if (target && index !== 0)
            service.focus(target.address);

    }

    function cancel() {
        if (root.active)
            root.finish();

    }

    function pick(index) {
        root.selectedIndex = index;
        root.commit();
    }

    function finish() {
        root.active = false;
        root.pendingSteps = 0;
        root.pendingCommit = false;
        showTimer.stop();
        popup.shown = false;
        // Harmless when the Alt release already left the submap; needed after a click.
        service.dispatch("hl.dsp.submap(\"reset\")");
    }

    SwitcherService {
        id: service

        onLoaded: {
            if (!root.active)
                return ;

            root.move(root.pendingSteps);
            root.pendingSteps = 0;
            if (root.pendingCommit)
                root.commit();

        }
    }

    // Asks Hyprland whether Alt is still held; once it isn't, Hyprland runs commit.
    Timer {
        id: releasePoll

        interval: root.releasePollInterval
        repeat: true
        running: root.active
        onTriggered: {
            if (!altCheck.running)
                altCheck.running = true;

        }
    }

    Process {
        id: altCheck

        command: ["hyprctl", "dispatch", "hl.dsp.global(hl.is_key_down(\"Alt_L\") and \"quickshell:switcherHeld\" or \"quickshell:switcherCommit\")"]
    }

    GlobalShortcut {
        name: "switcherNext"
        description: "Window switcher: next window"
        onPressed: root.step(1)
    }

    GlobalShortcut {
        name: "switcherPrev"
        description: "Window switcher: previous window"
        onPressed: root.step(-1)
    }

    GlobalShortcut {
        name: "switcherCancel"
        description: "Window switcher: close without switching"
        onPressed: root.cancel()
    }

    // Fired by the Alt check above, not by a key.
    GlobalShortcut {
        name: "switcherCommit"
        description: "Window switcher: go to the selected window"
        onPressed: root.commit()
    }

    // The Alt check's answer while Alt is still held; nothing to do.
    GlobalShortcut {
        name: "switcherHeld"
        description: "Window switcher: Alt still held (internal)"
    }

    // Closes the switcher if the window list never arrives after a commit.
    Timer {
        id: commitTimeout

        interval: 1000
        onTriggered: {
            if (root.active && root.pendingCommit) {
                console.warn("Switcher: window list never arrived, closing");
                root.finish();
            }
        }
    }

    Timer {
        id: showTimer

        interval: root.showDelay
        onTriggered: {
            if (root.active)
                popup.shown = true;

        }
    }

    IpcHandler {
        target: "switcher"

        function next(): void {
            root.step(1);
        }

        function prev(): void {
            root.step(-1);
        }

        function commit(): void {
            root.commit();
        }

        function cancel(): void {
            root.cancel();
        }
    }

    Component {
        id: iconsStyle

        SwitcherStyles.IconRow {
            windows: root.windows
            selectedIndex: root.selectedIndex
            onPicked: (index) => {
                return root.pick(index);
            }
        }

    }

    Component {
        id: previewsStyle

        SwitcherStyles.Previews {
            windows: root.windows
            selectedIndex: root.selectedIndex
            onPicked: (index) => {
                return root.pick(index);
            }
        }

    }

    Component {
        id: listStyle

        SwitcherStyles.WindowList {
            windows: root.windows
            selectedIndex: root.selectedIndex
            onPicked: (index) => {
                return root.pick(index);
            }
        }

    }

    SwitcherWindow {
        id: popup

        contentWidth: styleLoader.item?.implicitWidth ?? 320
        contentHeight: styleLoader.item?.implicitHeight ?? 120

        // Created as soon as switching starts, so it is ready when the window shows.
        Loader {
            id: styleLoader

            anchors.fill: parent
            active: root.active
            sourceComponent: root.styleComponents[root.styleId] ?? iconsStyle
        }

    }

}
