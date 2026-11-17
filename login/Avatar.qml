import QtQuick
import QtQuick.Effects

// Round profile picture from AccountsService (same picture GDM uses),
// or the first letter of the user name if there is no picture.
Item {
    id: root

    property string user: ""
    property real size: Style.px(44)

    width: size
    height: size

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.color: Style.text
        border.width: Style.px(2)
    }

    Text {
        anchors.centerIn: parent
        visible: picture.status !== Image.Ready
        text: root.user.charAt(0).toUpperCase()
        color: Style.text
        font.family: Style.font
        font.pixelSize: root.size * 0.42
    }

    Image {
        id: picture
        anchors.fill: parent
        anchors.margins: Style.px(3)
        source: root.user !== "" ? "file:///var/lib/AccountsService/icons/" + root.user : ""
        sourceSize.width: width * 2
        sourceSize.height: height * 2
        fillMode: Image.PreserveAspectCrop
        visible: false
    }

    Rectangle {
        id: mask
        anchors.fill: picture
        radius: width / 2
        visible: false
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: picture
        source: picture
        visible: picture.status === Image.Ready
        maskEnabled: true
        maskSource: mask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
    }
}
