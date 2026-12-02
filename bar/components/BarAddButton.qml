/**
 * BarAddButton.qml
 * ------------------------------------------------------------
 * Purpose: the + at the start or end of a side in edit mode. Click it to
 * open the Add plugin list there (BarAddPicker in a BarPopout); click it
 * again, or Esc, to close it.
 *     BarAddButton { side: "right"; place: "start"; screenName: "eDP-1" }
 *
 * HOW TO MODIFY:
 *   SIZE / LOOK: size below; the colors come from BarColors.
 *
 * NOTE: shown only in edit mode (BarSection decides which sides get one).
 */
import ".."
import QtQuick
import Quickshell

Item {
    id: root

    property string side: "right"
    // "start" or "end" of the side.
    property string place: "end"
    property string screenName: ""
    readonly property bool open: BarEditor.pickerAt(root.side, root.place, root.screenName)
    readonly property int size: Math.min(24, BarStyle.moduleHeight - 2)

    visible: BarEditor.active
    implicitWidth: visible ? size + 6 : 0
    implicitHeight: visible ? size + 6 : 0

    Rectangle {
        id: circle

        anchors.centerIn: parent
        width: root.size
        height: root.size
        radius: width / 2
        color: root.open || mouse.containsMouse ? Qt.rgba(BarColors.accent.r, BarColors.accent.g, BarColors.accent.b, 0.22) : "transparent"
        border.width: 1
        border.color: root.open || mouse.containsMouse ? BarColors.accent : BarColors.muted
        scale: mouse.pressed ? 0.9 : 1

        Text {
            anchors.centerIn: parent
            text: "+"
            color: root.open || mouse.containsMouse ? BarColors.accent : BarColors.muted
            font.family: BarStyle.font
            font.pixelSize: BarStyle.fontSize + 2
            font.bold: true
        }

        Behavior on scale {
            NumberAnimation {
                duration: BarStyle.anim(80)
            }

        }

    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.open)
                BarEditor.closePicker();
            else
                BarEditor.openPicker(BarEditor.edgeTarget(root.side, root.place, root.screenName));
        }
    }

    // The Add plugin list under the button.
    LazyLoader {
        active: root.open && root.visible

        BarPopout {
            module: root
            content: picker
            keyHandler: (event) => {
                return BarEditor.handleKey(event.key, event.modifiers, root.screenName, event.text);
            }
        }

    }

    Component {
        id: picker

        BarAddPicker {
        }

    }

}
