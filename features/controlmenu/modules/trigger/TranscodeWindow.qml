/**
 * TranscodeWindow.qml
 * ------------------------------------------------------------
 * Makes a smaller copy of an image, like Omarchy's Transcode.
 *
 * RESPONSIBILITY:
 * - Lists recent images from ~/Pictures, ~/Downloads and ~/Desktop,
 *   newest first (transcode.py list).
 * - Tab switches between Low, Medium and High.
 * - Enter writes <name>-<level>.jpg next to the image and shows a
 *   notification with the new size.
 *
 * HOW TO MODIFY:
 * - Change the sizes and qualities in LEVELS in transcode.py.
 * - Change the folders in FOLDERS in transcode.py.
 *
 * NOTE:
 * - Opened by Trigger.qml through open().
 * - Left with an empty search goes back to the Control Menu.
 * - Needs Pillow (python-pillow).
 */

import "../../../../ui" as Common
import "../../../../appearance" as Style
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    readonly property string script: Qt.resolvedUrl("transcode.py").toString().replace("file://", "")
    readonly property int windowWidth: Style.WindowSizes.keybindsWidth
    readonly property int windowHeight: Style.WindowSizes.keybindsHeight
    readonly property bool isOpen: popup.isOpen
    // The three levels, in Tab order: [id, label, what it is for].
    readonly property var levels: [["low", "Low", "1280 px · chat, email"], ["medium", "Medium", "1920 px · web, documents"], ["high", "High", "3840 px · keep, print"]]
    property int level: 1
    // Images from transcode.py list: {path, name, folder, size}.
    property var images: []
    property string query: ""
    property int selectedIndex: 0
    readonly property var filtered: {
        const words = root.query.toLowerCase().split(/\s+/).filter((word) => {
            return word !== "";
        });
        if (words.length === 0)
            return root.images;

        return root.images.filter((image) => {
            const haystack = (image.name + " " + image.folder).toLowerCase();
            return words.every((word) => {
                return haystack.includes(word);
            });
        });
    }

    signal backRequested()

    // Opens the window with a fresh list of images.
    function open() {
        root.query = "";
        root.selectedIndex = 0;
        searchField.clear();
        root.images = [];
        if (!listProcess.running)
            listProcess.running = true;

        popup.open();
        searchField.focusInput();
    }

    function close() {
        popup.close();
    }

    function move(step) {
        const count = root.filtered.length;
        if (count === 0)
            return ;

        root.selectedIndex = Math.max(0, Math.min(root.selectedIndex + step, count - 1));
        imageList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
    }

    // Transcodes the selected image at the chosen level.
    function choose() {
        const image = root.filtered[root.selectedIndex];
        if (!image || convertProcess.running)
            return ;

        root.close();
        convertProcess.command = ["python3", root.script, "convert", image.path, root.levels[root.level][0]];
        convertProcess.running = true;
    }

    function goBack() {
        root.close();
        root.backRequested();
    }

    function notify(title, body) {
        Quickshell.execDetached(["notify-send", "-a", "Transcode", title, body]);
    }

    onQueryChanged: {
        root.selectedIndex = 0;
        imageList.positionViewAtBeginning();
    }

    Process {
        id: listProcess

        command: ["python3", root.script, "list"]

        stdout: StdioCollector {
            onStreamFinished: {
                root.images = text.split("\n").filter((line) => {
                    return line.trim() !== "";
                }).map((line) => {
                    return JSON.parse(line);
                });
            }
        }
    }

    Process {
        id: convertProcess

        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "")
                    return ;

                const result = JSON.parse(text);
                root.notify("Saved " + result.name, result.from + "  →  " + result.to);
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "")
                    root.notify("Could not transcode", text.trim().split("\n").pop());

            }
        }
    }

    Common.CenteredPopup {
        id: popup

        contentWidth: root.windowWidth
        contentHeight: root.windowHeight

        ColumnLayout {
            anchors.fill: parent
            spacing: Style.Theme.spacingMd

            Common.CustomText {
                Layout.fillWidth: true
                text: "\u{F0D2E}  Transcode"
                font.pixelSize: Style.Theme.fontLarge
                font.weight: Font.Bold
                wrapMode: Text.NoWrap
            }

            // Low / Medium / High; Tab moves between them.
            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                Repeater {
                    model: root.levels

                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool chosen: index === root.level

                        Layout.fillWidth: true
                        implicitHeight: levelColumn.implicitHeight + Style.Theme.spacingSm * 2
                        radius: Style.Theme.radiusMd
                        color: chosen ? Qt.rgba(Style.Theme.accent.r, Style.Theme.accent.g, Style.Theme.accent.b, 0.18) : Style.Theme.surface
                        border.width: 1
                        border.color: chosen ? Style.Theme.accent : Style.Theme.border

                        ColumnLayout {
                            id: levelColumn

                            anchors.centerIn: parent
                            spacing: 0

                            Common.CustomText {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData[1]
                                font.bold: true
                                color: chosen ? Style.Theme.accent : Style.Theme.textPrimary
                            }

                            Common.CustomText {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData[2]
                                variant: "caption"
                            }

                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.level = index
                        }

                    }

                }

            }

            Common.SearchField {
                id: searchField

                Layout.fillWidth: true
                placeholder: "Search images..."
                onTextEdited: root.query = searchField.text
                onMoveRequested: (direction) => {
                    return root.move(direction);
                }
                onAccepted: root.choose()
                onCancelled: root.close()
                onKeyPressed: function(event) {
                    if (event.key === Qt.Key_Tab) {
                        root.level = (root.level + 1) % root.levels.length;
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Backtab) {
                        root.level = (root.level + root.levels.length - 1) % root.levels.length;
                        event.accepted = true;
                    } else if (searchField.text === "" && event.key === Qt.Key_Left) {
                        root.goBack();
                        event.accepted = true;
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: imageList

                    anchors.fill: parent
                    clip: true
                    spacing: Style.Theme.spacingXs
                    boundsBehavior: Flickable.StopAtBounds
                    model: popup.windowActive ? root.filtered : []

                    delegate: Common.SelectableItem {
                        id: row

                        required property var modelData
                        required property int index

                        width: imageList.width
                        implicitHeight: 52
                        selected: index === root.selectedIndex
                        onClicked: {
                            root.selectedIndex = index;
                            root.choose();
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Style.Theme.spacingSm
                            anchors.rightMargin: Style.Theme.spacingMd
                            spacing: Style.Theme.spacingMd

                            // Small preview.
                            Image {
                                Layout.preferredWidth: 40
                                Layout.preferredHeight: 40
                                source: "file://" + row.modelData.path
                                sourceSize.width: 80
                                sourceSize.height: 80
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: false
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                spacing: 0

                                Common.CustomText {
                                    Layout.fillWidth: true
                                    text: row.modelData.name
                                    wrapMode: Text.NoWrap
                                    elide: Text.ElideMiddle
                                }

                                Common.CustomText {
                                    Layout.fillWidth: true
                                    text: row.modelData.folder
                                    variant: "caption"
                                    wrapMode: Text.NoWrap
                                    elide: Text.ElideMiddle
                                }

                            }

                            Common.CustomText {
                                text: row.modelData.size
                                variant: "secondary"
                                wrapMode: Text.NoWrap
                            }

                        }

                    }

                }

                Common.CustomText {
                    anchors.centerIn: parent
                    text: listProcess.running ? "Finding images..." : root.images.length === 0 ? "No images in Pictures, Downloads or Desktop" : "No matching images"
                    variant: "secondary"
                    visible: root.filtered.length === 0
                }

            }

            Common.KeyHints {
                Layout.fillWidth: true
                leftText: "↑ ↓ Navigate  ·  Tab Quality  ·  ← Back"
                rightText: "Enter Transcode  ·  Esc Close"
            }

        }

    }

}
