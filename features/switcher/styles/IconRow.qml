/**
 * IconRow.qml
 * ------------------------------------------------------------
 * Switcher style: app icons in a row, the selected window's title below.
 *
 * HOW TO MODIFY:
 * - BIGGER OR SMALLER ICONS: iconSize.
 * - MORE ICONS PER ROW: maxColumns (more windows wrap to a new row).
 *
 * NOTE:
 * - Every style gets windows, selectedIndex and emits picked(index); its
 *   implicitWidth and implicitHeight size the popup. Copy this file for a new style.
 */

import "../../../appearance" as Style
import "../../../ui" as Common
import QtQuick

Item {
    id: root

    required property var windows
    required property int selectedIndex
    property int iconSize: 48
    property int maxColumns: 8
    readonly property int cellSize: root.iconSize + Style.Theme.spacingMd * 2
    readonly property int columns: Math.max(1, Math.min(root.windows.length, root.maxColumns))
    readonly property var selectedWindow: root.windows[root.selectedIndex] ?? null

    signal picked(int index)

    implicitWidth: Math.max(grid.implicitWidth, 320)
    implicitHeight: grid.implicitHeight + Style.Theme.spacingMd + title.implicitHeight

    Grid {
        id: grid

        anchors.horizontalCenter: parent.horizontalCenter
        columns: root.columns
        spacing: Style.Theme.spacingSm

        Repeater {
            model: root.windows

            delegate: Common.SelectableItem {
                required property var modelData
                required property int index

                width: root.cellSize
                height: root.cellSize
                radius: Style.Theme.radiusMd
                selected: index === root.selectedIndex
                border.width: 2
                border.color: selected ? Style.Theme.accent : "transparent"
                onClicked: root.picked(index)

                Image {
                    anchors.centerIn: parent
                    width: root.iconSize
                    height: root.iconSize
                    source: modelData.icon
                    sourceSize.width: root.iconSize
                    sourceSize.height: root.iconSize
                    fillMode: Image.PreserveAspectFit
                }

            }

        }

    }

    Common.CustomText {
        id: title

        anchors.top: grid.bottom
        anchors.topMargin: Style.Theme.spacingMd
        width: root.width
        horizontalAlignment: Text.AlignHCenter
        text: root.windows.length === 0 ? "No windows" : root.selectedWindow ? root.selectedWindow.title : ""
        variant: root.windows.length === 0 ? "secondary" : "body"
        wrapMode: Text.NoWrap
        elide: Text.ElideRight
    }

}
