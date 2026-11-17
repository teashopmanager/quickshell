/**
 * SessionPicker.qml
 * ------------------------------------------------------------
 * Bottom-left pill. Greeter: the session (Hyprland, …) with a menu to pick
 * another. Lock screen: a plain "Locked" (or "Preview") label.
 *
 * NOTE:
 * - Emits picked() after a session is chosen, so the style can refocus
 *   the password field.
 */

import QtQuick

Item {
    id: root

    property var ctl: null
    property bool lock: false

    signal picked()

    implicitWidth: pill.implicitWidth
    implicitHeight: pill.implicitHeight

    Pill {
        id: pill

        interactive: !root.lock
        active: !root.lock && root.ctl.openMenu === "session"
        text: root.lock ? (root.ctl.previewing ? "󰈈  Preview" : "󰌾  Locked") : "󰍹  " + (root.ctl.currentSession?.name ?? "No session") + "  " + (active ? "󰅃" : "󰅀")
        onClicked: root.ctl.openMenu = active ? "" : "session"
    }

    DropMenu {
        visible: !root.lock && root.ctl.openMenu === "session"
        anchors.left: pill.left
        anchors.bottom: pill.top
        anchors.bottomMargin: Style.px(10)

        Repeater {
            model: root.lock ? [] : root.ctl.sessions

            delegate: MenuRow {
                required property var modelData
                required property int index

                text: modelData.name
                selected: index === root.ctl.sessionIndex
                onClicked: {
                    root.ctl.sessionIndex = index;
                    root.ctl.openMenu = "";
                    root.picked();
                }
            }
        }
    }
}
