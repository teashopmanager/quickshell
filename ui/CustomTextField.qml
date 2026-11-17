/**
 * CustomTextField.qml
 * ------------------------------------------------------------
 * Provides a reusable themed single-line text field for Quickshell. Supports
 * an optional icon glyph, placeholder text, a focus highlight and a disabled
 * state.
 *
 * HOW TO MODIFY:
 * - Change implicitWidth and implicitHeight to adjust the default size.
 * - Change fontSize and bold to adjust typography.
 * - Modify border bindings to customize the focus highlight.
 * - Change shared colors in themes/<id>/theme.json and Theme.qml.
 * - To extend it:
 *     3. Handle additional keys through the keyPressed signal.
 *     4. Build specialized fields on top of it, like SearchField.qml.
 *
 * NOTE:
 * - text is an alias for the input's text.
 * - textEdited is emitted only when the user types.
 * - accepted is emitted when Enter is pressed.
 * - keyPressed forwards every key press; set event.accepted = true
 *   to stop the field from handling a key.
 * - Use focusInput() to give the field keyboard focus.
 * - Disabled fields have reduced opacity.
 * - Animations follow the global Theme settings.
 */

import "../appearance" as Style
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    // Current text of the field.
    property alias text: textInput.text
    // Text shown while the field is empty.
    property string placeholder: ""
    // Optional glyph shown before the text.
    property string icon: ""
    // Font size of the entered text.
    property int fontSize: Style.Theme.fontMedium
    // Displays the entered text in bold.
    property bool bold: false
    // Indicates whether the input has keyboard focus.
    readonly property bool inputFocused: textInput.activeFocus

    // Emitted when the user changes the text.
    signal textEdited()
    // Emitted when Enter is pressed.
    signal accepted()
    // Emitted for every key press before the field handles it.
    signal keyPressed(var event)

    // Gives the input keyboard focus.
    function focusInput() {
        textInput.forceActiveFocus();
    }

    // Removes all text.
    function clear() {
        textInput.text = "";
    }

    implicitWidth: 240
    implicitHeight: 44
    radius: Style.Theme.radiusMd
    color: Style.Theme.surface
    // Highlights the field while it has focus.
    border.width: textInput.activeFocus ? 2 : 1
    border.color: textInput.activeFocus ? Style.Theme.accent : Style.Theme.border
    // Reduces the opacity when the field is disabled.
    opacity: enabled ? 1 : 0.5

    // Arranges the optional icon and the input horizontally.
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Style.Theme.spacingMd
        anchors.rightMargin: Style.Theme.spacingMd
        spacing: Style.Theme.spacingSm

        // Displays the icon only when a glyph is provided.
        CustomText {
            visible: root.icon !== ""
            text: root.icon
            color: textInput.activeFocus ? Style.Theme.accent : Style.Theme.textSecondary
            font.pixelSize: Style.Theme.fontLarge
            wrapMode: Text.NoWrap
        }

        // Editable single-line text.
        TextInput {
            id: textInput

            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            color: Style.Theme.textPrimary
            font.family: Style.Theme.fontFamily
            font.pixelSize: root.fontSize
            font.bold: root.bold
            selectionColor: Style.Theme.accent
            selectedTextColor: Style.Theme.background
            selectByMouse: true
            clip: true
            onTextEdited: root.textEdited()
            onAccepted: root.accepted()
            Keys.onPressed: function(event) {
                root.keyPressed(event);
            }

            // Displays the placeholder while the field is empty.
            CustomText {
                anchors.fill: parent
                text: root.placeholder
                variant: "secondary"
                font.pixelSize: textInput.font.pixelSize
                font.bold: root.bold
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.NoWrap
                elide: Text.ElideRight
                visible: textInput.text === ""
            }

        }

    }

    // Animates the focus highlight using global effects settings.
    Behavior on border.color {
        enabled: Style.Theme.animationsEnabled

        ColorAnimation {
            duration: Style.Theme.animationDuration
        }

    }

}
