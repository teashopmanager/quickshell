/**
 * LoginCorner.qml
 * ------------------------------------------------------------
 * The status row: keyboard layout, network and battery (StatusIndicators),
 * the power menu and, in a test or preview, a Close button.
 *
 * NOTE:
 * - powerOpen is the power menu's state, so LoginForm can close it on Esc.
 * - Close quits the greeter test (qs -p greeter.qml) or ends the lock preview.
 */

import QtQuick

Row {
    id: root

    property var ctl: null
    property bool lock: false
    property alias powerOpen: powerButton.open
    readonly property bool testing: root.lock ? root.ctl.previewing : root.ctl.testMode

    signal layoutSwitched()

    z: 10
    spacing: Style.px(12)

    StatusIndicators {
        onLayoutSwitched: root.layoutSwitched()
    }

    PowerButton {
        id: powerButton

        testMode: root.testing
        onMessage: (text) => {
            root.ctl.message = text;
        }
    }

    Pill {
        visible: root.testing
        text: root.lock ? "󰅖  Close" : "󰅖  Close test"
        onClicked: {
            if (root.lock)
                root.ctl.unlock();
            else
                Qt.quit();
        }
    }
}
