/**
 * Previews.qml
 * ------------------------------------------------------------
 * Switcher style: a picture of every window with its icon and title below.
 *
 * HOW TO MODIFY:
 * - CHANGE THE PICTURE SIZE: cardWidth and previewHeight.
 * - MORE CARDS PER ROW: maxColumns (more windows wrap to a new row).
 *
 * NOTE:
 * - Each picture is captured once when the popup opens (live false).
 * - Windows Hyprland isn't drawing (other workspaces) may give no picture;
 *   then the app icon is shown instead.
 * - Same contract as IconRow.qml: windows, selectedIndex, picked(index).
 */

import "../../../appearance" as Style
import "../../../ui" as Common
import QtQuick
import Quickshell.Wayland

Item {
    id: root

    required property var windows
    required property int selectedIndex
    property int cardWidth: 220
    property int previewHeight: 136
    property int iconSize: 20
    property int maxColumns: 4
    readonly property int columns: Math.max(1, Math.min(root.windows.length, root.maxColumns))

    signal picked(int index)

    implicitWidth: root.windows.length === 0 ? 320 : grid.implicitWidth
    implicitHeight: root.windows.length === 0 ? empty.implicitHeight : grid.implicitHeight

    Grid {
        id: grid

        anchors.horizontalCenter: parent.horizontalCenter
        columns: root.columns
        spacing: Style.Theme.spacingMd

        Repeater {
            model: root.windows

            delegate: Common.SelectableItem {
                id: card

                required property var modelData
                required property int index

                width: root.cardWidth + Style.Theme.spacingSm * 2
                height: column.implicitHeight + Style.Theme.spacingSm * 2
                radius: Style.Theme.radiusMd
                selected: index === root.selectedIndex
                border.width: 2
                border.color: selected ? Style.Theme.accent : "transparent"
                onClicked: root.picked(index)

                Column {
                    id: column

                    anchors.fill: parent
                    anchors.margins: Style.Theme.spacingSm
                    spacing: Style.Theme.spacingSm

                    Rectangle {
                        width: root.cardWidth
                        height: root.previewHeight
                        radius: Style.Theme.radiusSm
                        color: Style.Theme.surface
                        clip: true

                        ScreencopyView {
                            id: capture

                            anchors.fill: parent
                            captureSource: card.modelData.toplevel?.wayland ?? null
                            live: false
                            constraintSize: Qt.size(root.cardWidth, root.previewHeight)
                        }

                        Image {
                            anchors.centerIn: parent
                            width: root.iconSize * 2
                            height: root.iconSize * 2
                            visible: !capture.hasContent
                            source: card.modelData.icon
                            sourceSize.width: width
                            sourceSize.height: height
                            fillMode: Image.PreserveAspectFit
                        }

                    }

                    Row {
                        width: root.cardWidth
                        spacing: Style.Theme.spacingSm

                        Image {
                            anchors.verticalCenter: parent.verticalCenter
                            width: root.iconSize
                            height: root.iconSize
                            source: card.modelData.icon
                            sourceSize.width: root.iconSize
                            sourceSize.height: root.iconSize
                            fillMode: Image.PreserveAspectFit
                        }

                        Common.CustomText {
                            width: root.cardWidth - root.iconSize - Style.Theme.spacingSm
                            text: card.modelData.title
                            variant: card.selected ? "body" : "secondary"
                            wrapMode: Text.NoWrap
                            elide: Text.ElideRight
                        }

                    }

                }

            }

        }

    }

    Common.CustomText {
        id: empty

        anchors.centerIn: parent
        visible: root.windows.length === 0
        text: "No windows"
        variant: "secondary"
    }

}
