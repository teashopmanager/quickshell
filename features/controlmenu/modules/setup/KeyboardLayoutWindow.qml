/**
 * KeyboardLayoutWindow.qml
 * ------------------------------------------------------------
 * Searchable window listing every keyboard layout and variant.
 *
 * RESPONSIBILITY:
 * - Opens in the shared CenteredPopup, like the timezone window.
 * - Lists every layout from keyboard.py list (about 600), plain layouts
 *   first, then variants like Dvorak or "no dead keys".
 * - Search matches names and codes: "swe", "german", "dvorak", "us".
 * - Layouts already in the rotation are marked.
 * - Enter or click adds the layout; the Control Menu opens at
 *   Setup › Input › Keyboard so you see the new list.
 *
 * NOTE:
 * - Opened by Keyboard.qml through open(codesInRotation).
 * - Left with an empty search goes back to the Control Menu.
 */

import "../../../../ui" as Common
import "../../../../appearance" as Style
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // Path to keyboard.py (set by Keyboard.qml).
    property string script: ""
    readonly property int windowWidth: Math.round(Style.WindowSizes.keybindsWidth * 0.75)
    readonly property int windowHeight: Style.WindowSizes.keybindsHeight
    readonly property bool isOpen: popup.isOpen
    // Every layout: {layout, variant, code, name}.
    property var layouts: []
    // Codes already in the rotation, e.g. ["se", "us"].
    property var inUse: []
    property string query: ""
    property int selectedIndex: 0
    readonly property var filtered: {
        const words = root.query.toLowerCase().split(/\s+/).filter((word) => {
            return word !== "";
        });
        if (words.length === 0)
            return root.layouts;

        return root.layouts.filter((item) => {
            const haystack = (item.name + " " + item.code).toLowerCase();
            return words.every((word) => {
                return haystack.includes(word);
            });
        });
    }

    // Emitted with the chosen code, e.g. "de:nodeadkeys".
    signal chosen(string code)
    signal backRequested()

    function open(codesInRotation) {
        root.inUse = codesInRotation || [];
        root.query = "";
        root.selectedIndex = 0;
        searchField.clear();
        if (root.layouts.length === 0 && !listProcess.running)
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
        layoutList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
    }

    function choose() {
        const item = root.filtered[root.selectedIndex];
        if (!item)
            return ;

        root.close();
        root.chosen(item.code);
    }

    function goBack() {
        root.close();
        root.backRequested();
    }

    onQueryChanged: {
        root.selectedIndex = 0;
        layoutList.positionViewAtBeginning();
    }

    Process {
        id: listProcess

        command: ["python3", root.script, "list"]

        stdout: StdioCollector {
            onStreamFinished: {
                root.layouts = text.split("\n").filter((line) => {
                    return line.trim() !== "";
                }).map((line) => {
                    return JSON.parse(line);
                });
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

            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                Common.CustomText {
                    Layout.fillWidth: true
                    text: "\u{F030C}  Add keyboard layout"
                    font.pixelSize: Style.Theme.fontLarge
                    font.weight: Font.Bold
                    wrapMode: Text.NoWrap
                }

                Common.CustomText {
                    text: root.inUse.join(", ")
                    variant: "secondary"
                    wrapMode: Text.NoWrap
                }

            }

            Common.SearchField {
                id: searchField

                Layout.fillWidth: true
                placeholder: "Search layouts (swedish, german, dvorak, us...)"
                onTextEdited: root.query = searchField.text
                onMoveRequested: (direction) => {
                    return root.move(direction);
                }
                onAccepted: root.choose()
                onCancelled: root.close()
                onKeyPressed: function(event) {
                    if (searchField.text === "" && event.key === Qt.Key_Left) {
                        root.goBack();
                        event.accepted = true;
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: layoutList

                    anchors.fill: parent
                    clip: true
                    spacing: Style.Theme.spacingXs
                    boundsBehavior: Flickable.StopAtBounds
                    model: popup.windowActive ? root.filtered : []

                    delegate: Common.SelectableItem {
                        id: row

                        required property var modelData
                        required property int index
                        readonly property bool added: root.inUse.includes(modelData.code)

                        width: layoutList.width
                        implicitHeight: Math.max(40, nameText.implicitHeight + Style.Theme.spacingSm * 2)
                        selected: index === root.selectedIndex
                        onClicked: {
                            root.selectedIndex = index;
                            root.choose();
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Style.Theme.spacingMd
                            anchors.rightMargin: Style.Theme.spacingMd
                            spacing: Style.Theme.spacingSm

                            Common.CustomText {
                                id: nameText

                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                text: row.modelData.name
                                font.bold: row.added
                                wrapMode: Text.NoWrap
                                elide: Text.ElideRight
                            }

                            Common.CustomText {
                                text: row.modelData.code
                                variant: "secondary"
                                wrapMode: Text.NoWrap
                            }

                            // Already in the rotation.
                            Common.CustomText {
                                text: "\u{F012C}"
                                color: Style.Theme.accent
                                visible: row.added
                            }

                        }

                    }

                }

                Common.CustomText {
                    anchors.centerIn: parent
                    text: listProcess.running ? "Loading layouts..." : root.layouts.length === 0 ? "No layouts found" : "No matching layouts"
                    variant: "secondary"
                    visible: root.filtered.length === 0
                }

            }

            Common.KeyHints {
                Layout.fillWidth: true
                leftText: "↑ ↓ Navigate  ·  ← Back"
                rightText: "Enter Add  ·  Esc Close"
            }

        }

    }

}
