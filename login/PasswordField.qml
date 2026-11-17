import QtQuick
import QtQuick.Controls

// Rounded password field with show/hide, coloured border states
// and a small shake when the password is wrong.
TextField {
    id: field

    property bool busy: false
    property bool error: false
    property bool revealed: false
    property string prompt: "Password"

    function clear() {
        text = "";
        forceActiveFocus();
    }

    function shake() {
        shakeAnimation.restart();
    }

    width: Style.px(440)
    height: Style.px(64)
    enabled: !busy
    echoMode: revealed ? TextInput.Normal : TextInput.Password
    passwordCharacter: "●"
    horizontalAlignment: TextInput.AlignHCenter
    verticalAlignment: TextInput.AlignVCenter
    leftPadding: Style.px(56)
    rightPadding: Style.px(56)
    placeholderText: prompt
    placeholderTextColor: Style.dim
    color: Style.text
    selectionColor: Style.accent
    font.family: Style.font
    font.pixelSize: Style.px(22)
    font.letterSpacing: revealed ? 0 : Style.px(4)

    SequentialAnimation {
        id: shakeAnimation

        NumberAnimation {
            target: offset
            property: "x"
            to: -Style.px(12)
            duration: 50
        }

        NumberAnimation {
            target: offset
            property: "x"
            to: Style.px(12)
            duration: 70
        }

        NumberAnimation {
            target: offset
            property: "x"
            to: -Style.px(8)
            duration: 60
        }

        NumberAnimation {
            target: offset
            property: "x"
            to: Style.px(6)
            duration: 60
        }

        NumberAnimation {
            target: offset
            property: "x"
            to: 0
            duration: 50
        }

    }

    // Eye: show / hide password
    Text {
        anchors.right: parent.right
        anchors.rightMargin: Style.px(22)
        anchors.verticalCenter: parent.verticalCenter
        text: field.revealed ? "󰈈" : "󰈉"
        color: eyeMouse.containsMouse ? Style.text : Style.muted
        font.family: Style.font
        font.pixelSize: Style.px(22)

        MouseArea {
            id: eyeMouse

            anchors.fill: parent
            anchors.margins: -Style.px(8)
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                field.revealed = !field.revealed;
                field.forceActiveFocus();
            }
        }

    }

    transform: Translate {
        id: offset
    }

    background: Rectangle {
        radius: height / 2
        color: "transparent"
        border.width: Style.px(2)
        border.color: field.busy ? Style.accent : field.error ? Style.error : field.activeFocus ? Style.text : Style.border

        Behavior on border.color {
            ColorAnimation {
                duration: 150
            }

        }

    }

}
