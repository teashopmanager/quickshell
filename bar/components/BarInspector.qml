/**
 * BarInspector.qml
 * ------------------------------------------------------------
 * Purpose: the card under a selected module in edit mode. Changes how
 * that one module looks and behaves: look, variant, display, color, what
 * it shows, and its hover card, slide-out, highlight and pulse. Every change is saved at once as
 *     "bar": { "modules": { "media": { "look": "chip", "color": "green", "popout": false } } }
 * in state/appearance.json and the bar updates live.
 * BarEditOverlay opens it (inside a BarPopout) when you click a module.
 *
 * HOW TO MODIFY:
 *   ADD A LOOK:   add it in BarStyle.moduleLooks and draw it in
 *                 BarModule.qml - it shows up here by itself.
 *   ADD A COLOR:  add its theme name to BarStyle.moduleColors.
 *   ADD A SWITCH: copy an InspectorToggle in BEHAVIOR; save with
 *                 BarEditor.setModuleValue(name, key, false / undefined).
 *   COLUMNS:      lookColumns (looks per row).
 *
 * NOTE: what a module can change comes from BarEditor.optionsFor(module):
 * Workspaces has its own looks, Tray has none, only modules with a
 * popout / expand / pulseLabel get those switches.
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
    readonly property bool hasOptions: options !== null && (options.looks.length > 0 || options.color || options.popout || options.expand || options.pulse || options.hover || options.displays.length > 0 || options.variants.length > 0)
    // The display and variant you see now.
    readonly property string display: module && "display" in module ? module.display : "text"
    readonly property string variant: module && "variant" in module ? module.variant : ""

    // A variant's name in the inspector: the module's own label, else
    // the name with a capital letter ("analog" -> "Analog").
    function variantLabel(name) {
        const own = root.module && root.module.variantLabels ? root.module.variantLabels[name] : undefined;
        return own ?? name.charAt(0).toUpperCase() + name.slice(1);
    }
    // The module's own settings ("" = follows the style / its default).
    readonly property string ownLook: BarStyle.moduleValue(name, "look", "")
    readonly property string ownColor: BarStyle.moduleValue(name, "color", "")
    readonly property string ownShow: BarStyle.moduleValue(name, "show", "")
    // The look you see now (own, else the style's).
    readonly property string look: module ? ("mode" in module ? module.mode : "look" in module ? module.look : "") : ""
    readonly property int labelWidth: 52
    readonly property int lookColumns: 4

    implicitWidth: 408
    implicitHeight: column.implicitHeight

    ColumnLayout {
        id: column

        width: root.implicitWidth
        spacing: 10

        // ---- Header: name, description, Reset ----
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    text: root.name + (BarEditor.isChanged(root.name) ? "  ·  changed" : "")
                    color: BarColors.foreground
                    font.family: BarStyle.font
                    font.pixelSize: BarStyle.fontSize + 1
                    font.bold: true
                }

                Text {
                    Layout.fillWidth: true
                    text: BarEditor.describe(root.name)
                    elide: Text.ElideRight
                    color: BarColors.muted
                    font.family: BarStyle.font
                    font.pixelSize: BarStyle.fontSize - 2
                }

            }

            // Opens the module's settings in the Control Menu (leaves edit mode).
            InspectorChip {
                visible: root.module !== null && "settingsRoute" in root.module && root.module.settingsRoute !== ""
                text: "Settings"
                key: "S"
                onClicked: BarEditor.openSettings(root.module.settingsRoute)
            }

            InspectorChip {
                visible: BarEditor.isChanged(root.name)
                text: "Reset"
                key: "⌫"
                onClicked: BarEditor.resetModule(root.name)
            }

        }

        Text {
            visible: !root.hasOptions
            text: "This module has nothing to change."
            color: BarColors.muted
            font.family: BarStyle.font
            font.pixelSize: BarStyle.fontSize
        }

        // ---- LOOK: a grid, every chip the same width ----
        RowLayout {
            visible: root.hasOptions && root.options.looks.length > 0
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.preferredWidth: root.labelWidth
                Layout.alignment: Qt.AlignTop
                topPadding: 5
                text: "Look"
                color: BarColors.muted
                font.family: BarStyle.font
                font.pixelSize: BarStyle.fontSize - 1
            }

            GridLayout {
                Layout.fillWidth: true
                columns: root.lookColumns
                columnSpacing: 4
                rowSpacing: 4

                Repeater {
                    model: root.options ? root.options.looks : []

                    delegate: InspectorChip {
                        required property string modelData
                        required property int index

                        Layout.fillWidth: true
                        Layout.preferredWidth: 10
                        text: BarStyle.lookLabels[modelData] ?? modelData
                        key: index < 9 ? String(index + 1) : ""
                        current: root.look === modelData
                        fromStyle: current && root.ownLook === ""
                        onClicked: BarEditor.setModuleValue(root.name, "look", modelData)
                    }

                }

            }

        }

        // ---- VARIANT: the module's own ways to show itself ----
        RowLayout {
            visible: root.hasOptions && root.options.variants.length > 0
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.preferredWidth: root.labelWidth
                Layout.alignment: Qt.AlignTop
                topPadding: 5
                text: "Variant"
                color: BarColors.muted
                font.family: BarStyle.font
                font.pixelSize: BarStyle.fontSize - 1
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 3
                columnSpacing: 4
                rowSpacing: 4

                Repeater {
                    model: root.options ? root.options.variants : []

                    delegate: InspectorChip {
                        required property string modelData
                        required property int index

                        Layout.fillWidth: true
                        Layout.preferredWidth: 10
                        text: root.variantLabel(modelData)
                        key: index === 0 ? "V" : ""
                        current: root.variant === modelData
                        onClicked: BarEditor.setModuleValue(root.name, "variant", index === 0 ? undefined : modelData)
                    }

                }

            }

        }

        // ---- DISPLAY: how the value is drawn (modules with a value) ----
        RowLayout {
            visible: root.hasOptions && root.options.displays.length > 0
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.preferredWidth: root.labelWidth
                Layout.alignment: Qt.AlignTop
                topPadding: 5
                text: "Display"
                color: BarColors.muted
                font.family: BarStyle.font
                font.pixelSize: BarStyle.fontSize - 1
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 4
                columnSpacing: 4
                rowSpacing: 4

                Repeater {
                    model: root.options ? root.options.displays : []

                    delegate: InspectorChip {
                        required property string modelData
                        required property int index

                        Layout.fillWidth: true
                        Layout.preferredWidth: 10
                        text: BarStyle.displayLabels[modelData] ?? modelData
                        key: index === 0 ? "D" : ""
                        current: root.display === modelData
                        onClicked: BarEditor.setModuleValue(root.name, "display", index === 0 ? undefined : modelData)
                    }

                }

            }

        }

        // ---- COLOR: "Own" (the module's tint), then the theme colors ----
        RowLayout {
            visible: root.hasOptions && root.options.color
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.preferredWidth: root.labelWidth
                text: "Color"
                color: BarColors.muted
                font.family: BarStyle.font
                font.pixelSize: BarStyle.fontSize - 1
            }

            InspectorChip {
                text: "Own"
                key: "C"
                current: root.ownColor === ""
                onClicked: BarEditor.setModuleValue(root.name, "color", undefined)
            }

            Flow {
                Layout.fillWidth: true
                spacing: 4

                Repeater {
                    model: BarStyle.moduleColors

                    delegate: Rectangle {
                        id: swatch

                        required property string modelData
                        readonly property bool current: root.ownColor === modelData

                        width: 18
                        height: 18
                        radius: 9
                        color: BarColors.named(modelData)
                        border.width: current ? 2 : 0
                        border.color: BarColors.foreground
                        scale: swatchMouse.pressed ? 0.9 : swatchMouse.containsMouse || current ? 1.15 : 1

                        MouseArea {
                            id: swatchMouse

                            anchors.fill: parent
                            anchors.margins: -2
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: BarEditor.setModuleValue(root.name, "color", swatch.modelData)
                        }

                        Behavior on scale {
                            NumberAnimation {
                                duration: BarStyle.anim(90)
                            }

                        }

                    }

                }

            }

        }

        // ---- SHOW: icon and text, icon only, text only ----
        RowLayout {
            visible: root.hasOptions && root.options.show
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.preferredWidth: root.labelWidth
                text: "Show"
                color: BarColors.muted
                font.family: BarStyle.font
                font.pixelSize: BarStyle.fontSize - 1
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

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
                        required property int index

                        Layout.fillWidth: true
                        Layout.preferredWidth: 10
                        text: modelData.text
                        key: index === 0 ? "I" : ""
                        current: root.ownShow === modelData.value || (modelData.value === "" && root.ownShow === "both")
                        onClicked: BarEditor.setModuleValue(root.name, "show", modelData.value)
                    }

                }

            }

        }

        // ---- BEHAVIOR: this module's card, slide-out and pulse ----
        ColumnLayout {
            visible: root.hasOptions && (root.options.popout || root.options.expand || root.options.pulse || root.options.hover)
            Layout.fillWidth: true
            spacing: 0

            Rectangle {
                Layout.fillWidth: true
                Layout.bottomMargin: 4
                implicitHeight: 1
                color: BarColors.border
            }

            InspectorToggle {
                visible: root.options !== null && root.options.popout
                Layout.fillWidth: true
                text: "Hover card"
                key: "H"
                note: BarStyle.popouts ? "" : "off for the whole bar"
                available: BarStyle.popouts
                checked: BarStyle.moduleValue(root.name, "popout", true) !== false
                onToggled: BarEditor.setModuleValue(root.name, "popout", checked ? false : undefined)
            }

            InspectorToggle {
                visible: root.options !== null && root.options.expand
                Layout.fillWidth: true
                text: "Slide-out"
                key: "E"
                note: BarStyle.expands ? "" : "off for the whole bar"
                available: BarStyle.expands
                checked: BarStyle.moduleValue(root.name, "expand", true) !== false
                onToggled: BarEditor.setModuleValue(root.name, "expand", checked ? false : undefined)
            }

            InspectorToggle {
                visible: root.options !== null && root.options.hover
                Layout.fillWidth: true
                text: "Hover highlight"
                key: "L"
                note: BarStyle.hoverHighlight ? "" : "off for the whole bar"
                available: BarStyle.hoverHighlight
                checked: BarStyle.moduleValue(root.name, "hover", true) !== false
                onToggled: BarEditor.setModuleValue(root.name, "hover", checked ? false : undefined)
            }

            InspectorToggle {
                visible: root.options !== null && root.options.pulse
                Layout.fillWidth: true
                text: root.module && "pulseLabel" in root.module ? root.module.pulseLabel : "Pulse"
                key: "P"
                note: BarStyle.animate ? "" : "animations are off"
                available: BarStyle.animate
                checked: BarStyle.moduleValue(root.name, "pulse", true) !== false
                onToggled: BarEditor.setModuleValue(root.name, "pulse", checked ? false : undefined)
            }

        }

        // ---- Footer: apply to all, keys ----
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: BarColors.border
        }

        RowLayout {
            visible: root.hasOptions && root.options.show
            Layout.fillWidth: true

            Item {
                Layout.fillWidth: true
            }

            InspectorChip {
                text: "This look on all"
                key: "A"
                onClicked: BarEditor.applyLookToAll(root.look)
            }

        }

        Text {
            Layout.fillWidth: true
            text: "1-9 look · V variant · D display · C color · I show · Tab next · Esc close"
            wrapMode: Text.WordWrap
            color: BarColors.muted
            font.family: BarStyle.font
            font.pixelSize: BarStyle.fontSize - 2
        }

    }

}
