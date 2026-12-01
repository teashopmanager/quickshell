/**
 * ActionMenu.qml
 * ------------------------------------------------------------
 * The ⋯ menu (also ? or .): every action for the open repo with its key.
 * Doubles as the list of keys.
 *
 * HOW TO MODIFY:
 * - WHICH ACTIONS: ctl.menuActions (GitProjects.qml).
 *
 * NOTE:
 * - Keys: ↑ ↓ pick, Enter run, Esc close; pressing an action's own key
 *   also runs it.
 */

import "../../appearance" as Style
import "../../ui" as Common
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: menu

    property var ctl
    property int index: 0

    function start() {
        menu.index = 0;
        list.forceActiveFocus();
    }

    function run(row) {
        if (row)
            menu.ctl.doAction(row[0]);
    }

    color: Qt.rgba(Style.Theme.background.r, Style.Theme.background.g, Style.Theme.background.b, 0.85)

    MouseArea {
        anchors.fill: parent
        onClicked: menu.ctl.dialog = ""
    }

    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: 44
        width: 360
        height: Math.min(parent.height - 60, list.contentHeight + Style.Theme.spacingMd * 2)
        radius: Style.Theme.radiusMd
        color: Style.Theme.surface
        border.width: 1
        border.color: Style.Theme.border

        ListView {
            id: list

            anchors.fill: parent
            anchors.margins: Style.Theme.spacingMd
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            model: menu.visible ? menu.ctl.menuActions : []
            currentIndex: menu.index
            highlightMoveDuration: 0
            Keys.onPressed: event => {
                const rows = menu.ctl.menuActions;
                if (event.key === Qt.Key_Down || event.text === "j") {
                    menu.index = Math.min(menu.index + 1, rows.length - 1);
                } else if (event.key === Qt.Key_Up || event.text === "k") {
                    menu.index = Math.max(menu.index - 1, 0);
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    menu.run(rows[menu.index]);
                } else if (event.key === Qt.Key_Escape || event.text === "?" || event.text === ".") {
                    menu.ctl.dialog = "";
                } else {
                    const row = rows.find(r => {
                        return r[2] !== "" && r[2] === event.text;
                    });
                    if (!row)
                        return;

                    menu.run(row);
                }
                event.accepted = true;
            }

            delegate: Rectangle {
                id: item

                required property var modelData
                required property int index

                width: list.width
                implicitHeight: itemRow.implicitHeight + Style.Theme.spacingSm * 2
                radius: Style.Theme.radiusSm
                color: item.index === menu.index ? Style.Theme.tint(Style.Theme.surface, Style.Theme.accent, 0.22) : itemMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"

                RowLayout {
                    id: itemRow

                    anchors.fill: parent
                    anchors.leftMargin: Style.Theme.spacingMd
                    anchors.rightMargin: Style.Theme.spacingMd

                    Common.CustomText {
                        Layout.fillWidth: true
                        text: item.modelData[1]
                        color: item.modelData[3] ? Style.Theme.error : Style.Theme.textPrimary
                        wrapMode: Text.NoWrap
                    }

                    Common.CustomText {
                        text: item.modelData[2]
                        variant: "caption"
                        color: Style.Theme.textSecondary
                    }
                }

                MouseArea {
                    id: itemMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: menu.run(item.modelData)
                }
            }
        }
    }
}
