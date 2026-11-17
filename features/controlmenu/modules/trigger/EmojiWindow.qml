/**
 * EmojiWindow.qml
 * ------------------------------------------------------------
 * Searchable grid of every emoji, like Omarchy's emoji picker.
 *
 * RESPONSIBILITY:
 * - Opens in the shared CenteredPopup.
 * - Shows every emoji from emojis.json, in Unicode order.
 * - Search matches names and keywords ("heart", "smile", "cat").
 * - Enter or click copies the emoji and types it into the window
 *   you were in (wtype, if installed).
 *
 * HOW TO MODIFY:
 * - Change the size of the cells with cellSize.
 * - Change what Enter does in choose().
 * - emojis.json is [emoji, name, keywords] per emoji; add your own
 *   keywords there to find emojis by your words.
 *
 * NOTE:
 * - Opened by Trigger.qml through open().
 * - Up/Down move a row, Tab/Shift+Tab one emoji, Left (empty search) goes back.
 * - Needs wl-clipboard (wl-copy). Typing needs wtype: sudo pacman -S wtype
 * - Colored emojis need an emoji font: sudo pacman -S noto-fonts-emoji
 */

import "../../../../ui" as Common
import "../../../../appearance" as Style
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    readonly property int windowWidth: Math.round(Style.WindowSizes.keybindsWidth * 0.7)
    readonly property int windowHeight: Style.WindowSizes.keybindsHeight
    // Size of one emoji cell.
    readonly property int cellSize: 44
    readonly property int columns: Math.max(1, Math.floor(grid.width / root.cellSize))
    readonly property bool isOpen: popup.isOpen
    // [emoji, name, keywords] for every emoji.
    property var emojis: []
    property string query: ""
    property int selectedIndex: 0
    // Emojis whose name or keywords contain every word of the search.
    readonly property var filtered: {
        const words = root.query.toLowerCase().split(/\s+/).filter((word) => {
            return word !== "";
        });
        if (words.length === 0)
            return root.emojis;

        return root.emojis.filter((item) => {
            const haystack = item[1] + " " + (item[2] || "");
            return words.every((word) => {
                return haystack.includes(word);
            });
        });
    }
    readonly property var selected: root.filtered[root.selectedIndex] || null

    signal backRequested()

    function open() {
        root.query = "";
        root.selectedIndex = 0;
        searchField.clear();
        popup.open();
        searchField.focusInput();
    }

    function close() {
        popup.close();
    }

    // Moves the selection by a number of emojis, without wrapping around.
    function move(step) {
        const count = root.filtered.length;
        if (count === 0)
            return ;

        root.selectedIndex = Math.max(0, Math.min(root.selectedIndex + step, count - 1));
        grid.positionViewAtIndex(root.selectedIndex, GridView.Contain);
    }

    // Copies the selected emoji and types it into the previous window.
    function choose() {
        if (!root.selected)
            return ;

        root.close();
        Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" | wl-copy; command -v wtype >/dev/null && { sleep 0.3; wtype -- \"$1\"; }", "sh", root.selected[0]]);
    }

    function goBack() {
        root.close();
        root.backRequested();
    }

    onQueryChanged: {
        root.selectedIndex = 0;
        grid.positionViewAtBeginning();
    }

    // emojis.json next to this file.
    FileView {
        id: dataFile

        path: Qt.resolvedUrl("emojis.json").toString().replace("file://", "")
        onLoaded: {
            try {
                root.emojis = JSON.parse(dataFile.text());
            } catch (error) {
                console.warn("EmojiWindow: emojis.json is not valid JSON:", error);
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
                    text: "\u{F0785}  Emoji"
                    font.pixelSize: Style.Theme.fontLarge
                    font.weight: Font.Bold
                    wrapMode: Text.NoWrap
                }

                Common.CustomText {
                    text: root.filtered.length + " of " + root.emojis.length
                    variant: "secondary"
                    wrapMode: Text.NoWrap
                }

            }

            Common.SearchField {
                id: searchField

                Layout.fillWidth: true
                placeholder: "Search emojis..."
                onTextEdited: root.query = searchField.text
                // Up/Down: one row.
                onMoveRequested: (direction) => {
                    return root.move(direction * root.columns);
                }
                onAccepted: root.choose()
                onCancelled: root.close()
                onKeyPressed: function(event) {
                    if (event.key === Qt.Key_Tab) {
                        root.move(1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Backtab) {
                        root.move(-1);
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

                GridView {
                    id: grid

                    anchors.fill: parent
                    clip: true
                    cellWidth: Math.floor(width / root.columns)
                    cellHeight: root.cellSize
                    boundsBehavior: Flickable.StopAtBounds
                    model: popup.windowActive ? root.filtered : []

                    delegate: Item {
                        required property var modelData
                        required property int index

                        width: grid.cellWidth
                        height: grid.cellHeight

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 2
                            radius: Style.Theme.radiusSm
                            color: index === root.selectedIndex ? Style.Theme.surfaceHover : mouse.containsMouse ? Qt.rgba(Style.Theme.surfaceHover.r, Style.Theme.surfaceHover.g, Style.Theme.surfaceHover.b, 0.5) : "transparent"
                            border.width: index === root.selectedIndex ? 1 : 0
                            border.color: Style.Theme.accent
                        }

                        Text {
                            anchors.centerIn: parent
                            text: modelData[0]
                            font.pixelSize: Math.round(root.cellSize * 0.55)
                        }

                        MouseArea {
                            id: mouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.selectedIndex = index;
                                root.choose();
                            }
                        }

                    }

                }

                Common.CustomText {
                    anchors.centerIn: parent
                    text: root.emojis.length === 0 ? "Loading emojis..." : "No matching emojis"
                    variant: "secondary"
                    visible: root.filtered.length === 0
                }

            }

            // Name of the selected emoji.
            Common.CustomText {
                Layout.fillWidth: true
                text: root.selected ? root.selected[0] + "  " + root.selected[1] : " "
                variant: "secondary"
                wrapMode: Text.NoWrap
                elide: Text.ElideRight
            }

            Common.KeyHints {
                Layout.fillWidth: true
                leftText: "↑ ↓ Row  ·  Tab Next  ·  ← Back"
                rightText: "Enter Insert  ·  Esc Close"
            }

        }

    }

}
