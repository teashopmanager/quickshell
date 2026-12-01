/**
 * BarInspector.qml
 * ------------------------------------------------------------
 * Purpose: the card under a selected module in edit mode. Changes how
 * that one module looks: its look, its color and what it shows. Every
 * change is saved at once as
 *     "bar": { "modules": { "media": { "look": "chip", "color": "green" } } }
 * in state/appearance.json and the bar updates live.
 * BarEditOverlay opens it (inside a BarPopout) when you click a module.
 *
 * HOW TO MODIFY:
 *   ADD A LOOK:   add it in BarStyle.moduleLooks and draw it in
 *                 BarModule.qml - it shows up here by itself.
 *   ADD A COLOR:  add its theme name to BarStyle.moduleColors.
 *   ADD A ROW:    copy the "Show" row; save with BarEditor.setModuleValue.
 *
 * NOTE: what a module can change comes from BarEditor.optionsFor(module):
 * Workspaces has its own looks, Tray has none.
 */
import ".."
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    // The module item and its folder name (set by BarEditOverlay).
    property Item module: null
    property string name: ""
    readonly property var options: BarEditor.optionsFor(module)
    readonly property bool hasOptions: options !== null && (options.looks.length > 0 || options.color)
    // The module's own settings ("" = follows the style / its default).
    readonly property string ownLook: BarStyle.moduleValue(name, "look", "")
    readonly property string ownColor: BarStyle.moduleValue(name, "color", "")
    readonly property string ownShow: BarStyle.moduleValue(name, "show", "")
    // The look you see now (own, else the style's).
    readonly property string look: module ? ("mode" in module ? module.mode : "look" in module ? module.look : "") : ""
    readonly property int labelWidth: 56

    implicitWidth: 340
    implicitHeight: column.implicitHeight

    ColumnLayout {
        id: column

        width: root.implicitWidth
        spacing: 8

        // ---- Header: name, description, "changed" ----
        RowLayout {
            Layout.fillWidth: true

            Text {
                text: root.name
                color: BarColors.foreground
                font.family: BarStyle.font
                font.pixelSize: BarStyle.fontSize + 1
                font.bold: true
            }

            Text {
                visible: BarEditor.isChanged(root.name)
                text: "changed"
                color: BarColors.accent
                font.family: BarStyle.font
                font.pixelSize: BarStyle.fontSize - 1
            }

            Item {
                Layout.fillWidth: true
            }

            InspectorChip {
                visible: BarEditor.isChanged(root.name)
                text: "Reset"
                key: "⌫"
                onClicked: BarEditor.resetModule(root.name)
            }

        }

        Text {
            Layout.fillWidth: true
            text: BarEditor.describe(root.name)
            color: BarColors.muted
            wrapMode: Text.WordWrap
            font.family: BarStyle.font
            font.pixelSize: BarStyle.fontSize - 1
        }

        Text {
            visible: !root.hasOptions
            text: "This module has no looks to change."
            color: BarColors.muted
            font.family: BarStyle.font
            font.pixelSize: BarStyle.fontSize
        }

        // ---- Look ----
        RowLayout {
            visible: root.hasOptions && root.options.looks.length > 0
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.preferredWidth: root.labelWidth
                Layout.alignment: Qt.AlignTop
                topPadding: 4
                text: "Look"
                color: BarColors.muted
                font.family: BarStyle.font
                font.pixelSize: BarStyle.fontSize
            }

            Flow {
                Layout.fillWidth: true
                spacing: 4

                Repeater {
                    model: root.options ? root.options.looks : []

                    delegate: InspectorChip {
                        required property string modelData
                        required property int index

                        text: BarStyle.lookLabels[modelData] ?? modelData
                        key: index < 9 ? String(index + 1) : ""
                        current: root.look === modelData
                        fromStyle: current && root.ownLook === ""
                        onClicked: BarEditor.setModuleValue(root.name, "look", modelData)
                    }

                }

            }

        }

        // ---- Color: "Own" (the module's tint), then the theme colors ----
        RowLayout {
            visible: root.hasOptions && root.options.color
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.preferredWidth: root.labelWidth
                Layout.alignment: Qt.AlignTop
                topPadding: 4
                text: "Color"
                color: BarColors.muted
                font.family: BarStyle.font
                font.pixelSize: BarStyle.fontSize
            }

            Flow {
                Layout.fillWidth: true
                spacing: 5

                InspectorChip {
                    text: "Own"
                    key: "C"
                    current: root.ownColor === ""
                    onClicked: BarEditor.setModuleValue(root.name, "color", undefined)
                }

                Repeater {
                    model: BarStyle.moduleColors

                    delegate: Rectangle {
                        id: swatch

                        required property string modelData
                        readonly property bool current: root.ownColor === modelData

                        width: 22
                        height: 22
                        radius: 11
                        color: BarColors.named(modelData)
                        border.width: current ? 2 : swatchMouse.containsMouse ? 1 : 0
                        border.color: BarColors.foreground
                        scale: swatchMouse.containsMouse ? 1.12 : 1

                        MouseArea {
                            id: swatchMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: BarEditor.setModuleValue(root.name, "color", swatch.modelData)
                        }

                        Behavior on scale {
                            NumberAnimation {
                                duration: BarStyle.anim(100)
                            }

                        }

                    }

                }

            }

        }

        // ---- Show: icon and text, icon only, text only ----
        RowLayout {
            visible: root.hasOptions && root.options.show
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.preferredWidth: root.labelWidth
                text: "Show"
                color: BarColors.muted
                font.family: BarStyle.font
                font.pixelSize: BarStyle.fontSize
            }

            Repeater {
                model: [{
                    "value": "",
                    "text": "Both"
                }, {
                    "value": "icon",
                    "text": "Icon"
                }, {
                    "value": "text",
                    "text": "Text"
                }]

                delegate: InspectorChip {
                    required property var modelData

                    text: modelData.text
                    current: root.ownShow === modelData.value || (modelData.value === "" && root.ownShow === "both")
                    onClicked: BarEditor.setModuleValue(root.name, "show", modelData.value)
                }

            }

            Item {
                Layout.fillWidth: true
            }

        }

        // ---- Apply to all ----
        RowLayout {
            visible: root.hasOptions && root.options.show
            Layout.fillWidth: true

            Item {
                Layout.fillWidth: true
            }

            InspectorChip {
                text: "Use this look on every module"
                key: "A"
                onClicked: BarEditor.applyLookToAll(root.look)
            }

        }

        // ---- Keys ----
        Text {
            Layout.fillWidth: true
            text: "Tab next · 1-9 look · C color · I icon/text · Esc close"
            color: BarColors.muted
            wrapMode: Text.WordWrap
            font.family: BarStyle.font
            font.pixelSize: BarStyle.fontSize - 2
        }

    }

}
