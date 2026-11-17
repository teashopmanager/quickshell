/**
 * PokemonPopup.qml
 * ------------------------------------------------------------
 * Popup window for the Who's That Pokémon game.
 *
 * IPC COMMANDS:
 * - qs ipc call pokemon toggle
 * - qs ipc call pokemon open
 * - qs ipc call pokemon close
 *
 * HOW TO MODIFY:
 * - Change popupWidth and popupHeight to resize the popup.
 * - Change the window, shadow and transition in
 *   ui/CenteredPopup.qml and Appearance > Effects.
 * - Modify Keys.onEscapePressed to change keyboard behavior.
 */

import "../../ui" as Common
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    readonly property int popupWidth: 440
    readonly property int popupHeight: 680

    // Opens the popup and focuses the answer field.
    function open() {
        popup.open();
        game.focusAnswer();
    }

    // Closes the popup.
    function close() {
        popup.close();
    }

    // Toggles popup visibility.
    function toggle() {
        if (popup.isOpen)
            root.close();
        else
            root.open();
    }

    IpcHandler {
        target: "pokemon"

        function toggle(): void {
            root.toggle();
        }

        function open(): void {
            root.open();
        }

        function close(): void {
            root.close();
        }
    }

    // Shared centered popup window.
    Common.CenteredPopup {
        id: popup

        contentWidth: root.popupWidth
        contentHeight: root.popupHeight

        // Catches Escape from anywhere inside the game.
        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: function(event) {
                root.close();
                event.accepted = true;
            }

            Pokemon {
                id: game

                anchors.fill: parent
                shown: popup.windowActive
            }

        }

    }

}
