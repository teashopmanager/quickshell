/**
 * WindowList.qml
 * ------------------------------------------------------------
 * Switcher style: rows like the app launcher, with the workspace on the right.
 *
 * HOW TO MODIFY:
 * - WIDER LIST: listWidth.
 * - MORE ROWS BEFORE IT SCROLLS: maxRows.
 * - CHANGE THE HINTS: the KeyHints at the bottom.
 *
 * NOTE:
 * - Same contract as IconRow.qml: windows, selectedIndex, picked(index).
 */

import "../../../appearance" as Style
import "../../../ui" as Common
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    required property var windows
    required property int selectedIndex
    property int listWidth: 520
    property int maxRows: 8
    property int rowHeight: 42
    property int iconSize: 26
    readonly property int visibleRows: Math.max(1, Math.min(root.windows.length, root.maxRows))

    signal picked(int index)

    implicitWidth: root.listWidth
    implicitHeight: list.height + Style.Theme.spacingMd + hints.implicitHeight

    onSelectedIndexChanged: list.positionViewAtIndex(root.selectedIndex, ListView.Contain)

    ListView {
        id: list

        width: root.width
        height: root.visibleRows * root.rowHeight + (root.visibleRows - 1) * spacing
        clip: true
        spacing: Style.Theme.spacingXs
        boundsBehavior: Flickable.StopAtBounds
        interactive: false
        model: root.windows

        delegate: Common.SelectableItem {
            required property var modelData
            required property int index

            width: list.width
            implicitHeight: root.rowHeight
            selected: index === root.selectedIndex
            onClicked: root.picked(index)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Style.Theme.spacingMd
                anchors.rightMargin: Style.Theme.spacingMd
                spacing: Style.Theme.spacingSm

                Image {
                    Layout.preferredWidth: root.iconSize
                    Layout.preferredHeight: root.iconSize
                    source: modelData.icon
                    sourceSize.width: root.iconSize
                    sourceSize.height: root.iconSize
                    fillMode: Image.PreserveAspectFit
                }

                Common.CustomText {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: modelData.title
                    font.weight: selected ? Font.Bold : Font.Normal
                    wrapMode: Text.NoWrap
                    elide: Text.ElideRight
                }

                Common.CustomText {
                    text: modelData.workspace
                    variant: "caption"
                    color: selected ? Style.Theme.accent : Style.Theme.textSecondary
                }

            }

        }

    }

    Common.CustomText {
        anchors.centerIn: list
        visible: root.windows.length === 0
        text: "No windows"
        variant: "secondary"
    }

    Common.KeyHints {
        id: hints

        anchors.top: list.bottom
        anchors.topMargin: Style.Theme.spacingMd
        width: root.width
        leftText: "Tab Next  ·  Shift+Tab Back"
        rightText: "Release Alt Switch  ·  Esc Cancel"
    }

}
