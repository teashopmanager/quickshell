/**
 * WikiWindow.qml
 * ------------------------------------------------------------
 * Searches the Arch Wiki, the Hyprland wiki or the Quickshell docs and opens
 * the result in your browser (Learn › Wiki search).
 *
 * RESPONSIBILITY:
 * - A text field: type what you look for, Enter opens the search.
 * - Tab switches between the sources.
 * - An empty search opens the source's front page.
 *
 * HOW TO MODIFY:
 * - Add or change a source in sources: [name, glyph, front page,
 *   search address (the text is added at the end)].
 *
 * NOTE:
 * - Opened by Learn.qml through open().
 * - Opens with xdg-open, so your default browser is used
 *   (Setup › System › Default apps).
 * - Left with an empty field goes back to the Control Menu.
 */

import "../../../../ui" as Common
import "../../../../appearance" as Style
import QtQuick
import QtQuick.Layouts
import Quickshell

Scope {
    id: root

    // [name, glyph, front page, search address]
    readonly property var sources: [["Arch Wiki", "\u{F08C7}", "https://wiki.archlinux.org", "https://wiki.archlinux.org/index.php?search="], ["Hyprland wiki", "\u{F0F36}", "https://wiki.hypr.land", "https://duckduckgo.com/?q=site%3Awiki.hypr.land+"], ["Quickshell docs", "\u{F0614}", "https://quickshell.org/docs", "https://duckduckgo.com/?q=site%3Aquickshell.org+"]]
    property int source: 0
    property string query: ""
    readonly property bool isOpen: popup.isOpen

    signal backRequested()

    function open() {
        root.query = "";
        searchField.clear();
        popup.open();
        searchField.focusInput();
    }

    function close() {
        popup.close();
    }

    // Opens the search (or the front page) in the browser.
    function search() {
        const s = root.sources[root.source];
        const text = root.query.trim();
        root.close();
        Quickshell.execDetached(["xdg-open", text === "" ? s[2] : s[3] + encodeURIComponent(text)]);
    }

    Common.CenteredPopup {
        id: popup

        contentWidth: Math.round(Style.WindowSizes.keybindsWidth * 0.7)
        contentHeight: column.implicitHeight

        ColumnLayout {
            id: column

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Style.Theme.spacingMd

            Common.CustomText {
                Layout.fillWidth: true
                text: "\u{F0349}  Wiki search"
                font.pixelSize: Style.Theme.fontLarge
                font.weight: Font.Bold
            }

            // The sources; Tab moves between them.
            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                Repeater {
                    model: root.sources

                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool chosen: index === root.source

                        Layout.fillWidth: true
                        implicitHeight: sourceText.implicitHeight + Style.Theme.spacingSm * 2
                        radius: Style.Theme.radiusMd
                        color: chosen ? Qt.rgba(Style.Theme.accent.r, Style.Theme.accent.g, Style.Theme.accent.b, 0.18) : Style.Theme.surface
                        border.width: 1
                        border.color: chosen ? Style.Theme.accent : Style.Theme.border

                        Common.CustomText {
                            id: sourceText

                            anchors.centerIn: parent
                            text: modelData[1] + "  " + modelData[0]
                            font.bold: chosen
                            color: chosen ? Style.Theme.accent : Style.Theme.textPrimary
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.source = index
                        }

                    }

                }

            }

            Common.SearchField {
                id: searchField

                Layout.fillWidth: true
                placeholder: "Search " + root.sources[root.source][0] + "..."
                onTextEdited: root.query = searchField.text
                onAccepted: root.search()
                onCancelled: root.close()
                onKeyPressed: function(event) {
                    if (event.key === Qt.Key_Tab) {
                        root.source = (root.source + 1) % root.sources.length;
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Backtab) {
                        root.source = (root.source + root.sources.length - 1) % root.sources.length;
                        event.accepted = true;
                    } else if (searchField.text === "" && event.key === Qt.Key_Left) {
                        root.close();
                        root.backRequested();
                        event.accepted = true;
                    }
                }
            }

            Common.KeyHints {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(implicitHeight, Style.Theme.fontMedium + Style.Theme.spacingMd)
                leftText: "Tab Source  ·  ← Back"
                rightText: "Enter Search  ·  Esc Close"
            }

        }

    }

}
