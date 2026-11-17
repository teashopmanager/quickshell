/**
 * MenuItem.qml
 * ------------------------------------------------------------
 * A single row in the Control Menu.
 *
 * RESPONSIBILITY:
 * - Displays an image or icon glyph, a label and an optional description.
 * - Uses SelectableItem for selection, hover and clicks.
 * - Emits activated when the row is clicked.
 * - Shows › for submenus and ↵ on the selected action row.
 * - Shows hint on the right when set, e.g. a keyboard shortcut.
 * - Shows an on/off switch when checked is true or false.
 *
 * HOW TO MODIFY:
 * - Change implicitHeight to adjust the row height.
 * - Change iconBoxSize to adjust the icon background size.
 * - The icon and its box take the row's tint (Theme.named(tintName))
 *   or swatch; set "tint" on a module in modules/.
 * - Change selection colors in ui/SelectableItem.qml.
 *
 * NOTE:
 * - Selection is owned by ControlMenu.qml, not by the row.
 * - The icon property expects a Unicode or icon-font glyph.
 * - When image is set it is shown instead of the glyph.
 * - SVG images need the qt6-svg package; PNG works without it.
 * - pointerEntered is inherited from SelectableItem.
 */

import "../../../appearance" as Style
import "../../../ui" as Common
import QtQuick
import QtQuick.Layouts

Common.SelectableItem {
    id: root

    // Defines the icon glyph shown in the icon box.
    property string icon: ""
    // Optional image shown instead of the glyph.
    property string image: ""
    // Size of the image inside the icon box.
    property int imageSize: 22
    // true shows the image as a wide thumbnail (backgrounds), not an icon.
    property bool preview: false
    // Pixel size of the glyph inside the icon box.
    property int glyphSize: 24
    // Defines the main text of the row.
    property string label: ""
    // Defines optional secondary text below the label.
    property string description: ""
    // Shows a submenu arrow instead of the Enter hint.
    property bool hasSubmenu: false
    // Optional short text on the right, e.g. "SUPER + Q".
    property string hint: ""
    // true or false shows an on/off switch; null hides it.
    property var checked: null
    // Indicates whether the row shows a switch.
    readonly property bool hasSwitch: root.checked === true || root.checked === false
    // Sets the size of the square icon background.
    property int iconBoxSize: 36
    // Theme color name for the icon, e.g. "blue" (see Theme.named()).
    property string tintName: ""
    // Exact icon color, wins over tintName (e.g. a theme's accent).
    property string swatch: ""
    // Marks the active choice with a ✓.
    property bool current: false
    // The icon's color, also used to tint its box.
    readonly property color tintColor: root.swatch !== "" ? root.swatch : Style.Theme.named(root.tintName)

    // Emitted when the row is clicked.
    signal activated()

    implicitHeight: root.preview ? 76 : 56
    onClicked: root.activated()

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Style.Theme.spacingSm
        anchors.rightMargin: Style.Theme.spacingMd
        spacing: Style.Theme.spacingMd

        // Icon background.
        Rectangle {
            Layout.preferredWidth: root.preview ? 112 : root.iconBoxSize
            Layout.preferredHeight: root.preview ? 63 : root.iconBoxSize
            clip: root.preview
            radius: Style.Theme.radiusSm
            // Surface tinted with the icon's color, a bit stronger when selected.
            color: Style.Theme.tint(Style.Theme.surface, root.tintColor, root.selected ? 0.28 : 0.18)

            // Image icon, used when an image is set.
            Image {
                anchors.centerIn: parent
                width: root.preview ? parent.width : root.imageSize
                height: root.preview ? parent.height : root.imageSize
                source: root.image
                sourceSize.width: root.preview ? 224 : root.imageSize * 2
                sourceSize.height: root.preview ? 126 : root.imageSize * 2
                fillMode: root.preview ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                smooth: true
                mipmap: true
                asynchronous: true
                visible: root.image !== ""
            }

            // Glyph icon, used when no image is set.
            Common.CustomText {
                anchors.centerIn: parent
                text: root.icon
                color: root.tintColor
                font.pixelSize: root.glyphSize
                wrapMode: Text.NoWrap
                visible: root.image === ""
            }

        }

        // Label and description.
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 2

            Common.CustomText {
                Layout.fillWidth: true
                text: root.label
                font.bold: true
                wrapMode: Text.NoWrap
                elide: Text.ElideRight
            }

            Common.CustomText {
                Layout.fillWidth: true
                text: root.description
                variant: "caption"
                wrapMode: Text.NoWrap
                elide: Text.ElideRight
                visible: root.description !== ""
            }

        }

        // Hint chip on the right, e.g. a keyboard shortcut.
        Rectangle {
            Layout.maximumWidth: root.width * 0.45
            implicitWidth: hintText.implicitWidth + Style.Theme.spacingSm * 2
            implicitHeight: hintText.implicitHeight + Style.Theme.spacingXs * 2
            radius: Style.Theme.radiusSm
            color: Style.Theme.surface
            border.width: 1
            border.color: root.selected ? Style.Theme.accent : Style.Theme.border
            visible: root.hint !== ""

            Common.CustomText {
                id: hintText

                anchors.fill: parent
                anchors.leftMargin: Style.Theme.spacingSm
                anchors.rightMargin: Style.Theme.spacingSm
                text: root.hint
                variant: "caption"
                color: root.selected ? Style.Theme.accent : Style.Theme.textSecondary
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.NoWrap
                elide: Text.ElideLeft
            }

        }

        // On/off switch, drawn like CustomToggle but not interactive;
        // the row itself toggles on Enter or click.
        Rectangle {
            implicitWidth: 40
            implicitHeight: 22
            radius: height / 2
            color: root.checked === true ? Style.Theme.accent : Style.Theme.surfaceHover
            visible: root.hasSwitch

            Rectangle {
                width: 16
                height: 16
                radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                x: root.checked === true ? parent.width - width - 3 : 3
                color: root.checked === true ? Style.Theme.background : Style.Theme.textSecondary

                Behavior on x {
                    enabled: Style.Theme.animationsEnabled

                    NumberAnimation {
                        duration: Style.Theme.animationDuration
                        easing.type: Easing.OutCubic
                    }

                }

            }

            Behavior on color {
                enabled: Style.Theme.animationsEnabled

                ColorAnimation {
                    duration: Style.Theme.animationDuration
                }

            }

        }

        // ✓ on the active choice (the current theme, font, ...).
        Common.CustomText {
            text: "✓"
            color: Style.Theme.success
            font.bold: true
            wrapMode: Text.NoWrap
            visible: root.current
        }

        // › for submenus, ↵ on the selected action row.
        Common.CustomText {
            text: root.hasSubmenu ? "›" : "↵"
            color: root.selected ? Style.Theme.accent : Style.Theme.textSecondary
            font.pixelSize: root.hasSubmenu ? Style.Theme.fontLarge : Style.Theme.fontSmall
            wrapMode: Text.NoWrap
            visible: root.hasSubmenu || (root.selected && root.hint === "" && !root.hasSwitch)
        }

    }

}
