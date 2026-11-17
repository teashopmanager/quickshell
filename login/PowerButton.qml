import QtQuick
import Quickshell

// Power pill with a menu above it: suspend, restart, shut down.
Item {
    id: root

    property bool open: false
    property bool testMode: false

    signal message(string text)

    function run(action, label) {
        open = false;
        if (testMode)
            message("Test mode: " + label);
        else
            Quickshell.execDetached(["systemctl", action]);
    }

    implicitWidth: pill.implicitWidth
    implicitHeight: pill.implicitHeight

    Pill {
        id: pill

        text: "󰐥"
        active: root.open
        onClicked: root.open = !root.open
    }

    DropMenu {
        visible: root.open
        width: Style.px(240)
        anchors.right: pill.right
        anchors.bottom: pill.top
        anchors.bottomMargin: Style.px(10)

        MenuRow {
            icon: "󰒲"
            text: "Suspend"
            onClicked: root.run("suspend", text)
        }

        MenuRow {
            icon: "󰜉"
            text: "Restart"
            onClicked: root.run("reboot", text)
        }

        MenuRow {
            icon: "󰐥"
            text: "Shutdown"
            onClicked: root.run("poweroff", text)
        }

    }

}
