/**
 * QrWindow.qml
 * ------------------------------------------------------------
 * Shows a QR code made from the clipboard (qr.sh create), so a phone can scan
 * it, e.g. to open a link on the phone.
 *
 * NOTE:
 * - Opened by Trigger.qml through open().
 * - Esc or Enter closes it; Left goes back to the Control Menu.
 * - Needs qrencode and wl-clipboard.
 */

import "../../../../ui" as Common
import "../../../../appearance" as Style
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    readonly property string script: Qt.resolvedUrl("qr.sh").toString().replace("file://", "")
    readonly property int size: 360
    // The QR image and the text it holds.
    property string image: ""
    property string text: ""
    property string error: ""

    signal backRequested()

    function open() {
        root.image = "";
        root.error = "";
        createProcess.running = true;
        textProcess.running = true;
        popup.open();
        keys.forceActiveFocus();
    }

    function close() {
        popup.close();
    }

    Process {
        id: createProcess

        command: [root.script, "create"]

        stdout: StdioCollector {
            // A new name each time, so the Image doesn't show an old code.
            onStreamFinished: {
                if (text.trim() !== "")
                    root.image = "file://" + text.trim() + "?" + Date.now();

            }
        }

        stderr: StdioCollector {
            onStreamFinished: root.error = text.trim()
        }
    }

    // The clipboard text, shown under the code.
    Process {
        id: textProcess

        command: ["wl-paste", "--no-newline"]

        stdout: StdioCollector {
            onStreamFinished: root.text = text
        }
    }

    Common.CenteredPopup {
        id: popup

        contentWidth: root.size + Style.Theme.spacingLg * 2
        contentHeight: column.implicitHeight

        Item {
            id: keys

            anchors.fill: parent
            focus: true
            Keys.onPressed: (event) => {
                if (event.key === Qt.Key_Left) {
                    root.close();
                    root.backRequested();
                } else if ([Qt.Key_Escape, Qt.Key_Return, Qt.Key_Enter].includes(event.key)) {
                    root.close();
                } else {
                    return ;
                }
                event.accepted = true;
            }
        }

        ColumnLayout {
            id: column

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Style.Theme.spacingMd

            Common.CustomText {
                Layout.fillWidth: true
                text: "\u{F0432}  QR code"
                font.pixelSize: Style.Theme.fontLarge
                font.weight: Font.Bold
            }

            // White frame so phones read it on dark themes too.
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: root.size
                Layout.preferredHeight: root.size
                radius: Style.Theme.radiusMd
                color: "white"

                Image {
                    anchors.fill: parent
                    anchors.margins: 8
                    source: root.image
                    fillMode: Image.PreserveAspectFit
                    smooth: false
                    cache: false
                    visible: root.image !== ""
                }

                Common.CustomText {
                    anchors.centerIn: parent
                    width: parent.width - 32
                    horizontalAlignment: Text.AlignHCenter
                    text: root.error !== "" ? root.error : "Making the code..."
                    color: "black"
                    visible: root.image === ""
                }

            }

            Common.CustomText {
                Layout.fillWidth: true
                text: root.text
                variant: "secondary"
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.NoWrap
                elide: Text.ElideMiddle
            }

            Common.KeyHints {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(implicitHeight, Style.Theme.fontMedium + Style.Theme.spacingMd)
                leftText: "← Back"
                rightText: "Esc Close"
            }

        }

    }

}
