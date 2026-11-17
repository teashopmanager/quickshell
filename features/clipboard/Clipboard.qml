/**
 * Clipboard.qml
 * ------------------------------------------------------------
 * Displays a simple clipboard history popup for Quickshell. Supports
 * searching, keyboard navigation, copying and deleting.
 *
 * HOW TO MODIFY:
 * - Change Clipboard dimensions in appearance/WindowSizes.qml.
 * - Change colors, spacing and typography through Theme.qml.
 * - Change the window, shadow, search field or hints in
 *   ui/CenteredPopup.qml, ui/SearchField.qml
 *   and ui/KeyHints.qml.
 * - To extend it:
 *     - Add additional shortcuts in the SearchField onKeyPressed handler.
 *     - Modify ClipboardEntry.qml to change item appearance.
 *     - Modify ClipboardService.qml to change clipboard behavior.
 *
 * NOTE:
 * - Requires ClipboardService.qml and components/ClipboardEntry.qml.
 * - Takes its size from appearance/WindowSizes.qml.
 * - Enter copies, Del deletes, Ctrl+Del clears, Esc closes.
 */

import "../../ui" as Common
import "../../appearance" as Style
import "./components" as ClipboardComponents
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // Currently selected entry.
    property int selectedIndex: 0
    // Clipboard size, set in appearance/WindowSizes.qml.
    readonly property int clipboardWidth: Style.WindowSizes.clipboardWidth
    readonly property int clipboardHeight: Style.WindowSizes.clipboardHeight

    // Opens the popup and refreshes clipboard history.
    function open() {
        root.selectedIndex = 0;
        clipboardService.query = "";
        searchField.clear();
        clipboardService.refresh();
        popup.open();
        searchField.focusInput();
    }

    // Closes the popup.
    function close() {
        popup.close();
    }

    // Toggles clipboard visibility.
    function toggle() {
        if (popup.isOpen)
            root.close();
        else
            root.open();
    }

    // Moves the selection without wrapping around.
    function moveSelection(direction) {
        const count = clipboardService.results.length;
        if (count === 0)
            return ;

        root.selectedIndex = Math.max(0, Math.min(root.selectedIndex + direction, count - 1));
        resultsList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
    }

    // Copies the selected clipboard entry and closes the popup.
    function copySelected() {
        const entry = clipboardService.results[root.selectedIndex];
        if (!entry)
            return ;

        if (clipboardService.select(entry))
            root.close();

    }

    // Deletes the selected clipboard entry.
    function deleteSelected() {
        const entry = clipboardService.results[root.selectedIndex];
        if (!entry)
            return ;

        clipboardService.remove(entry);
    }

    // Clears all clipboard entries.
    function clearAll() {
        clipboardService.clearAll();
        root.selectedIndex = 0;
    }

    // Provides clipboard history and actions.
    ClipboardService {
        id: clipboardService
    }

    // Resets the selection when results change.
    Connections {
        function onQueryChanged() {
            root.selectedIndex = 0;
            resultsList.positionViewAtBeginning();
        }

        function onResultsChanged() {
            root.selectedIndex = Math.max(0, Math.min(root.selectedIndex, clipboardService.results.length - 1));
        }

        target: clipboardService
    }

    // Exposes clipboard controls through Quickshell IPC.
    IpcHandler {
        target: "clipboard"

        function toggle(): void {
            root.toggle();
        }

        function open(): void {
            root.open();
        }

        function close(): void {
            root.close();
        }
    }

    // Shared centered popup window.
    Common.CenteredPopup {
        id: popup

        // Opened often: keep the window, so it opens instantly.
        keepLoaded: true

        contentWidth: root.clipboardWidth
        contentHeight: root.clipboardHeight

        // Main clipboard layout.
        ColumnLayout {
            anchors.fill: parent
            spacing: Style.Theme.spacingMd

            // Clipboard title and entry count.
            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                Common.CustomText {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: "<font color=\"" + Style.Theme.named("cyan") + "\">󰅌</font>&nbsp;&nbsp;Clipboard"
                    textFormat: Text.RichText
                    font.pixelSize: Style.Theme.fontLarge
                    font.weight: Font.Bold
                    wrapMode: Text.NoWrap
                    elide: Text.ElideRight
                }

                Common.CustomText {
                    text: clipboardService.results.length + " items"
                    variant: "secondary"
                    wrapMode: Text.NoWrap
                }

            }

            // Search field with list navigation and clipboard shortcuts.
            Common.SearchField {
                id: searchField

                Layout.fillWidth: true
                placeholder: "Search clipboard..."
                onTextEdited: clipboardService.query = searchField.text
                onMoveRequested: (direction) => {
                    return root.moveSelection(direction);
                }
                onAccepted: root.copySelected()
                onCancelled: root.close()
                // Clipboard-specific keys on top of the shared navigation.
                onKeyPressed: function(event) {
                    if (event.key === Qt.Key_Delete && (event.modifiers & Qt.ControlModifier)) {
                        root.clearAll();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Delete) {
                        root.deleteSelected();
                        event.accepted = true;
                    }
                }
            }

            // Clipboard history with an overlaid empty state.
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: resultsList

                    anchors.fill: parent
                    clip: true
                    spacing: Style.Theme.spacingXs
                    boundsBehavior: Flickable.StopAtBounds
                    model: clipboardService.results

                    delegate: ClipboardComponents.ClipboardEntry {
                        required property var modelData
                        required property int index

                        width: resultsList.width
                        entryData: modelData
                        selected: index === root.selectedIndex
                        searchQuery: clipboardService.query
                        onCopyRequested: {
                            clipboardService.select(modelData);
                            root.close();
                        }
                        onDeleteRequested: {
                            clipboardService.remove(modelData);
                        }
                    }

                }

                // Loading, error and empty states.
                Common.CustomText {
                    anchors.centerIn: parent
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: clipboardService.loading ? "Loading clipboard..." : clipboardService.error !== "" ? clipboardService.error : "Clipboard is empty"
                    variant: "caption"
                    wrapMode: Text.NoWrap
                    elide: Text.ElideRight
                    visible: clipboardService.loading || clipboardService.error !== "" || clipboardService.results.length === 0
                }

            }

            // Keyboard shortcut hints.
            Common.KeyHints {
                Layout.fillWidth: true
                leftText: "↑ ↓ Navigate"
                rightText: "Enter Copy  ·  Del Delete  ·  Ctrl+Del Clear  ·  Esc Close"
            }

        }

    }

}
