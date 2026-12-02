/**
 * BarAddPicker.qml
 * ------------------------------------------------------------
 * Purpose: the Add plugin list in edit mode: every plugin that is not on
 * the bar, grouped by category, with its description. Short on purpose:
 * about six rows show, scroll or type to find the rest.
 *   typing      search names and descriptions
 *   ↑ ↓ / Tab   choose          Enter        add
 *   Shift+Enter add as a new group            Esc   close
 * Click a row to add it, Shift+click for a new group.
 *
 * HOW TO MODIFY:
 *   ROWS SHOWN:  visibleRows; row height: rowHeight.
 *   CATEGORIES:  the "Category:" line in each Module.qml header, and their
 *                order in BarEditor.categoryOrder.
 *
 * NOTE: the list, the search text and the highlighted row live in
 * BarEditor (pickerItems, pickerQuery, pickerIndex); keys come through
 * BarEditor.handleKey, from the bar or from this card.
 */
import ".."
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    readonly property int visibleRows: 6
    readonly property int rowHeight: 24
    readonly property int headerHeight: 18
    readonly property var items: BarEditor.pickerItems
    // A row starts a new category when it differs from the row before.
    function startsCategory(index) {
        return index === 0 || root.items[index - 1].category !== root.items[index].category;
    }

    implicitWidth: 320
    implicitHeight: column.implicitHeight

    ColumnLayout {
        id: column

        width: root.implicitWidth
        spacing: 6

        // ---- Header ----
        RowLayout {
            Layout.fillWidth: true

            Text {
                text: BarEditor.picker && BarEditor.picker.place === "after" ? "Add after " + BarEditor.picker.afterName : "Add plugin"
                color: BarColors.foreground
                font.family: BarStyle.font
                font.pixelSize: BarStyle.fontSize + 1
                font.bold: true
            }

            Item {
                Layout.fillWidth: true
            }

            Text {
                text: BarEditor.unusedModules.length + " not on the bar"
                color: BarColors.muted
                font.family: BarStyle.font
                font.pixelSize: BarStyle.fontSize - 2
            }

        }

        // ---- Search (typed on the keyboard) ----
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: BarStyle.fontSize + 12
            radius: 6
            color: "transparent"
            border.width: 1
            border.color: BarEditor.pickerQuery !== "" ? BarColors.accent : BarColors.border

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: BarEditor.pickerQuery !== "" ? BarEditor.pickerQuery + "▏" : "Type to search"
                color: BarEditor.pickerQuery !== "" ? BarColors.foreground : BarColors.muted
                font.family: BarStyle.font
                font.pixelSize: BarStyle.fontSize - 1
            }

        }

        // ---- The list: short, scrolls ----
        ListView {
            id: list

            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, root.visibleRows * root.rowHeight + 2 * root.headerHeight)
            visible: root.items.length > 0
            clip: true
            model: root.items
            currentIndex: BarEditor.pickerIndex
            boundsBehavior: Flickable.StopAtBounds
            onCurrentIndexChanged: list.positionViewAtIndex(list.currentIndex, ListView.Contain)

            delegate: Column {
                id: entry

                required property var modelData
                required property int index
                readonly property bool current: index === BarEditor.pickerIndex

                width: list.width

                // Category title above the first row of a category.
                Text {
                    visible: root.startsCategory(entry.index)
                    height: visible ? root.headerHeight : 0
                    leftPadding: 4
                    verticalAlignment: Text.AlignBottom
                    text: entry.modelData.category
                    color: BarColors.muted
                    font.family: BarStyle.font
                    font.pixelSize: BarStyle.fontSize - 2
                }

                Rectangle {
                    width: parent.width
                    height: root.rowHeight
                    radius: 6
                    color: entry.current ? Qt.rgba(BarColors.accent.r, BarColors.accent.g, BarColors.accent.b, 0.18) : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 6
                        spacing: 8

                        Text {
                            text: entry.modelData.name
                            color: entry.current ? BarColors.accent : BarColors.foreground
                            font.family: BarStyle.font
                            font.pixelSize: BarStyle.fontSize - 1
                            font.bold: entry.current
                        }

                        Text {
                            Layout.fillWidth: true
                            text: entry.modelData.description
                            elide: Text.ElideRight
                            color: BarColors.muted
                            font.family: BarStyle.font
                            font.pixelSize: BarStyle.fontSize - 2
                        }

                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: BarEditor.pickerIndex = entry.index
                        onClicked: (mouse) => {
                            BarEditor.pickerIndex = entry.index;
                            BarEditor.addPicked((mouse.modifiers & Qt.ShiftModifier) !== 0);
                        }
                    }

                }

            }

        }

        Text {
            visible: root.items.length === 0
            text: BarEditor.unusedModules.length === 0 ? "Every plugin is on the bar." : "No plugin matches \"" + BarEditor.pickerQuery + "\"."
            color: BarColors.muted
            font.family: BarStyle.font
            font.pixelSize: BarStyle.fontSize - 1
        }

        Text {
            Layout.fillWidth: true
            text: "↑↓ · Enter add · Shift+Enter new group · Esc"
            wrapMode: Text.WordWrap
            color: BarColors.muted
            font.family: BarStyle.font
            font.pixelSize: BarStyle.fontSize - 2
        }

    }

}
