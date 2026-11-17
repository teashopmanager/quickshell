/**
 * AboutWindow.qml
 * ------------------------------------------------------------
 * Window with system information, like fastfetch without the logo.
 *
 * RESPONSIBILITY:
 * - Opens in the shared CenteredPopup.
 * - Shows Hardware, Software and Age / Uptime / Update sections.
 * - Reads every value from about.py (one JSON object).
 * - c copies everything as text, r refreshes, Esc closes.
 *
 * HOW TO MODIFY:
 * - Add, remove or reorder rows:
 * - Edit sections below. Each row has an icon, a label and the key
 *   of its value in about.py.
 * - Add a new value:
 * - Add a function and a key in about.py, then a row here.
 * - Change the width:
 * - Change windowWidth. The height follows the content.
 * - Change a section color:
 * - Change its tint (a theme color name, see Theme.named()).
 *
 * NOTE:
 * - Opened by About.qml through open().
 * - The Theme row also shows the theme's colors as dots.
 */

import "../../../../appearance" as Style
import "../../../../ui" as Common
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // Width of the window. The height follows the content.
    readonly property int windowWidth: 480
    // Width of the label column ("Packages", "Updated", ...).
    readonly property int labelWidth: 84
    // Path to the data script next to this file.
    readonly property string scriptPath: Qt.resolvedUrl("about.py").toString().replace("file://", "")
    // Values from about.py, by key.
    property var info: ({
    })
    // True while about.py runs.
    readonly property bool loading: aboutProcess.running
    // Indicates whether the window is open.
    readonly property bool isOpen: popup.isOpen
    // Theme colors shown as dots on the Theme row.
    readonly property var dotColors: ["red", "orange", "yellow", "green", "cyan", "blue", "magenta"]
    // Sections and rows. "key" is the value's key in about.py.
    // ADD A ROW: add {icon, label, key} to a section.
    readonly property var sections: [{
        "title": "Hardware",
        "tint": "green",
        "rows": [{
            "icon": "\u{F0322}",
            "label": "PC",
            "key": "host"
        }, {
            "icon": "\u{F0EE0}",
            "label": "CPU",
            "key": "cpu"
        }, {
            "icon": "\u{F08AE}",
            "label": "GPU",
            "key": "gpu"
        }, {
            "icon": "\u{F0379}",
            "label": "Display",
            "key": "display"
        }, {
            "icon": "\u{F02CA}",
            "label": "Disk",
            "key": "disk"
        }, {
            "icon": "\u{F035B}",
            "label": "Memory",
            "key": "memory"
        }, {
            "icon": "\u{F04E1}",
            "label": "Swap",
            "key": "swap"
        }]
    }, {
        "title": "Software",
        "tint": "blue",
        "rows": [{
            "icon": "\u{F08C7}",
            "label": "OS",
            "key": "os"
        }, {
            "icon": "\u{F033D}",
            "label": "Kernel",
            "key": "kernel"
        }, {
            "icon": "\u{F056E}",
            "label": "WM",
            "key": "wm"
        }, {
            "icon": "\u{F0614}",
            "label": "Shell",
            "key": "shell"
        }, {
            "icon": "\u{F018D}",
            "label": "Terminal",
            "key": "terminal"
        }, {
            "icon": "\u{F03D6}",
            "label": "Packages",
            "key": "packages"
        }, {
            "icon": "\u{F03D8}",
            "label": "Theme",
            "key": "theme",
            "dots": true
        }, {
            "icon": "\u{F06D6}",
            "label": "Font",
            "key": "font"
        }]
    }, {
        "title": "Age / Uptime / Update",
        "tint": "magenta",
        "rows": [{
            "icon": "\u{F051F}",
            "label": "OS Age",
            "key": "osAge"
        }, {
            "icon": "\u{F0150}",
            "label": "Uptime",
            "key": "uptime"
        }, {
            "icon": "\u{F06B0}",
            "label": "Updated",
            "key": "updated"
        }]
    }]

    // Emitted when the user wants to go back to the Control Menu.
    signal backRequested()

    // Opens the window and reads fresh values.
    function open() {
        root.refresh();
        popup.open();
        keyHandler.forceActiveFocus();
    }

    // Closes the window.
    function close() {
        popup.close();
    }

    // Toggles the window.
    function toggle() {
        if (popup.isOpen)
            root.close();
        else
            root.open();
    }

    // Closes the window and asks to return to the previous menu.
    function goBack() {
        root.close();
        root.backRequested();
    }

    // Runs about.py again.
    function refresh() {
        if (!aboutProcess.running)
            aboutProcess.running = true;

    }

    // Value of a key, or a placeholder while loading.
    function valueOf(key) {
        const value = root.info[key];
        if (value !== undefined && value !== "")
            return value;

        return root.loading ? "..." : "-";
    }

    // Every section as plain text, for the clipboard.
    function asText() {
        const lines = [root.valueOf("user")];
        root.sections.forEach((section) => {
            lines.push("", section.title);
            section.rows.forEach((row) => {
                lines.push(row.label.padEnd(10) + root.valueOf(row.key));
            });
        });
        return lines.join("\n");
    }

    // Copies all info to the clipboard.
    function copy() {
        copyProcess.command = ["wl-copy", root.asText()];
        copyProcess.startDetached();
    }

    // Reads the values from about.py.
    Process {
        id: aboutProcess

        command: ["python3", root.scriptPath]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.info = JSON.parse(text);
                } catch (error) {
                    console.warn("AboutWindow: could not read about.py output:", error);
                }
            }
        }

    }

    // Copies text to the clipboard.
    Process {
        id: copyProcess
    }

    // Shared centered popup window.
    Common.CenteredPopup {
        id: popup

        contentWidth: root.windowWidth
        contentHeight: content.implicitHeight + Style.Theme.spacingMd

        // Keyboard shortcuts: c copy, r refresh, Esc close.
        Item {
            id: keyHandler

            anchors.fill: parent
            focus: true
            Keys.onPressed: (event) => {
                if (event.key === Qt.Key_Escape)
                    root.close();
                else if (event.key === Qt.Key_Left)
                    root.goBack();
                else if (event.key === Qt.Key_C)
                    root.copy();
                else if (event.key === Qt.Key_R)
                    root.refresh();
                else
                    return ;
                event.accepted = true;
            }
        }

        ColumnLayout {
            id: content

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            spacing: Style.Theme.spacingLg

            // Title and user@host.
            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                Common.CustomText {
                    Layout.fillWidth: true
                    text: "\u{F02FD}  About"
                    font.pixelSize: Style.Theme.fontLarge
                    font.weight: Font.Bold
                    wrapMode: Text.NoWrap
                }

                Common.CustomText {
                    text: root.valueOf("user")
                    variant: "secondary"
                    wrapMode: Text.NoWrap
                }

            }

            // One framed section per entry in sections.
            Repeater {
                model: popup.windowActive ? root.sections : []

                delegate: Item {
                    id: section

                    required property var modelData
                    readonly property color tintColor: Style.Theme.named(modelData.tint)
                    readonly property real lineTop: header.height / 2

                    Layout.fillWidth: true
                    implicitHeight: sectionColumn.implicitHeight

                    ColumnLayout {
                        id: sectionColumn

                        anchors.left: parent.left
                        anchors.right: parent.right
                        spacing: 0

                        // Top border with the title in the middle.
                        RowLayout {
                            id: header

                            Layout.fillWidth: true
                            spacing: Style.Theme.spacingSm

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: Style.Theme.border
                            }

                            Common.CustomText {
                                text: section.modelData.title
                                variant: "caption"
                                wrapMode: Text.NoWrap
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: Style.Theme.border
                            }

                        }

                        // Rows: icon, label, value.
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.margins: Style.Theme.spacingMd
                            Layout.topMargin: Style.Theme.spacingSm
                            spacing: Style.Theme.spacingXs

                            Repeater {
                                model: section.modelData.rows

                                delegate: RowLayout {
                                    required property var modelData

                                    Layout.fillWidth: true
                                    spacing: Style.Theme.spacingSm

                                    Common.CustomText {
                                        Layout.preferredWidth: Style.Theme.fontLarge + 4
                                        text: modelData.icon
                                        color: section.tintColor
                                        horizontalAlignment: Text.AlignHCenter
                                        wrapMode: Text.NoWrap
                                    }

                                    Common.CustomText {
                                        Layout.preferredWidth: root.labelWidth
                                        text: modelData.label
                                        color: section.tintColor
                                        wrapMode: Text.NoWrap
                                    }

                                    Common.CustomText {
                                        Layout.fillWidth: !modelData.dots
                                        Layout.minimumWidth: 0
                                        text: root.valueOf(modelData.key)
                                        wrapMode: Text.NoWrap
                                        elide: Text.ElideRight
                                    }

                                    // Theme colors, only on the Theme row.
                                    Row {
                                        visible: modelData.dots === true
                                        spacing: 3

                                        Repeater {
                                            model: root.dotColors

                                            delegate: Rectangle {
                                                required property string modelData

                                                width: 9
                                                height: 9
                                                radius: 4.5
                                                color: Style.Theme.named(modelData)
                                            }

                                        }

                                    }

                                    // Pushes the dots left on the Theme row.
                                    Item {
                                        Layout.fillWidth: modelData.dots === true
                                        visible: modelData.dots === true
                                    }

                                }

                            }

                        }

                    }

                    // Left, right and bottom border, from the middle of the title down.
                    Rectangle {
                        x: 0
                        y: section.lineTop
                        width: 1
                        height: section.height - section.lineTop
                        color: Style.Theme.border
                    }

                    Rectangle {
                        x: section.width - 1
                        y: section.lineTop
                        width: 1
                        height: section.height - section.lineTop
                        color: Style.Theme.border
                    }

                    Rectangle {
                        x: 0
                        y: section.height - 1
                        width: section.width
                        height: 1
                        color: Style.Theme.border
                    }

                }

            }

            // Keyboard shortcut hints. Explicit height, since KeyHints
            // doesn't report one and would end up outside the window.
            Common.KeyHints {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(implicitHeight, Style.Theme.fontMedium + Style.Theme.spacingMd + 1)
                leftText: "← Back  ·  c Copy  ·  r Refresh"
                rightText: "Esc Close"
            }

        }

    }

}
