/**
 * AppItem.qml
 * ------------------------------------------------------------
 * Reusable application item for the Quickshell App Launcher.
 *
 * HOW TO MODIFY:
 * - Change the item height:
 * - Update implicitHeight.
 * - Change the application icon size:
 * - Update iconSize.
 * - Change the selection appearance:
 * - Modify ui/SelectableItem.qml.
 *
 * NOTE:
 * - AppLauncher.qml manages keyboard navigation.
 * - AppService.qml provides application data.
 * - This component does not launch applications directly.
 */

import "../../../appearance" as Style
import "../../../ui" as Common
import "../../../ui/TextUtils.js" as TextUtils
import QtQuick
import QtQuick.Layouts
import Quickshell

Common.SelectableItem {
    id: root

    // Application information.
    property string appName: ""
    property string appIcon: ""
    // Search query used to highlight matching application names.
    property string searchQuery: ""
    // Size of the application icon.
    property int iconSize: 26
    // The launcher's color, a theme color name (see Theme.named()).
    property string tintName: "blue"
    readonly property color tintColor: Style.Theme.named(root.tintName)

    // Requests launching the application.
    signal activated()

    implicitHeight: 42
    onClicked: root.activated()

    // Application content.
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Style.Theme.spacingMd
        anchors.rightMargin: Style.Theme.spacingMd
        spacing: Style.Theme.spacingSm

        // Displays the application's installed icon in a small box,
        // tinted with the launcher's color on the selected row.
        Rectangle {
            Layout.preferredWidth: root.iconSize + 8
            Layout.preferredHeight: root.iconSize + 8
            radius: Style.Theme.radiusSm
            color: root.selected ? Style.Theme.tint(Style.Theme.surface, root.tintColor, 0.28) : Style.Theme.surface

            Image {
                anchors.centerIn: parent
                width: root.iconSize
                height: root.iconSize
                source: root.appIcon
                sourceSize.width: root.iconSize
                sourceSize.height: root.iconSize
                fillMode: Image.PreserveAspectFit
            }

        }

        // Displays the application name with highlighted matches.
        Common.CustomText {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: TextUtils.highlightMatch(root.appName, root.searchQuery, root.tintColor)
            textFormat: Text.RichText
            font.weight: Font.Bold
            wrapMode: Text.NoWrap
            elide: Text.ElideRight
        }

        // Indicates the currently selected application.
        Common.CustomText {
            text: "↵"
            variant: "caption"
            color: root.tintColor
            visible: root.selected
        }

    }

}
