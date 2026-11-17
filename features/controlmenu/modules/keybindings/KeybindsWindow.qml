/**
 * KeybindsWindow.qml
 * ------------------------------------------------------------
 * Searchable window listing every active Hyprland keybind.
 *
 * RESPONSIBILITY:
 * - Opens in the shared CenteredPopup, larger than the Control Menu.
 * - Shows a two-column table: shortcut and description.
 * - Searches shortcuts, descriptions and commands.
 * - Opens keybinds.lua on Enter or click.
 * - Asks to go back to the Control Menu on Left or Backspace.
 *
 * HOW TO MODIFY:
 * - Change the window size:
 * - Change "keybinds" under "popups" in state/appearance.json.
 *   The change shows as soon as the file is saved.
 * - Change the column widths:
 * - Update shortcutWidth.
 * - Change the row appearance:
 * - Modify KeybindRow.qml.
 * - Change how binds are read:
 * - Modify services/KeybindsService.qml.
 *
 * NOTE:
 * - Search words are matched separately, so "super 1" finds
 *   "SUPER + 1" and "move left" finds "Move window left".
 * - Opened by Learn.qml through open().
 * - Left or Backspace with an empty search emits backRequested;
 *   Learn.qml reopens the Control Menu.
 */

import "../../../../ui" as Common
import "../../../../services" as Services
import "../../../../appearance" as Style
import QtQuick
import QtQuick.Layouts
import Quickshell

Scope {
    id: root

    // Path to the keybinds file opened on Enter.
    property string keybindsFile: ""
    // Shared keybind data.
    readonly property var service: Services.KeybindsService
    // Window size from state/appearance.json (popups.keybinds).
    readonly property int windowWidth: Style.WindowSizes.keybindsWidth
    readonly property int windowHeight: Style.WindowSizes.keybindsHeight
    // Width of the shortcut column.
    readonly property int shortcutWidth: Math.round(root.windowWidth * 0.36)
    // Indicates whether the window is open.
    readonly property bool isOpen: popup.isOpen
    // Current search text.
    property string query: ""
    // Currently selected row.
    property int selectedIndex: 0
    // Binds matching every word of the search.
    readonly property var filteredBinds: {
        const words = root.query.toLowerCase().split(/[\s+]+/).filter((word) => {
            return word !== "";
        });
        if (words.length === 0)
            return root.service.binds;

        return root.service.binds.filter((bind) => {
            const haystack = [bind.shortcut, bind.description, bind.dispatcher, bind.arg, bind.submap].join(" ").toLowerCase();
            return words.every((word) => {
                return haystack.includes(word);
            });
        });
    }

    // Emitted when the user wants to go back to the previous menu.
    signal backRequested()

    // Opens the window with a fresh list and an empty search.
    function open() {
        root.query = "";
        root.selectedIndex = 0;
        searchField.clear();
        root.service.refresh();
        popup.open();
        searchField.focusInput();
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

    // Moves the selection without wrapping around.
    function moveSelection(direction) {
        const count = root.filteredBinds.length;
        if (count === 0)
            return ;

        root.selectedIndex = Math.max(0, Math.min(root.selectedIndex + direction, count - 1));
        bindList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
    }

    // Closes the window and asks to return to the previous menu.
    function goBack() {
        root.close();
        root.backRequested();
    }

    // Closes the window and opens keybinds.lua.
    function editKeybinds() {
        root.close();
        if (root.keybindsFile !== "")
            Services.EditorService.openFile(root.keybindsFile);

    }

    // Starts at the top whenever the search changes.
    onQueryChanged: {
        root.selectedIndex = 0;
        bindList.positionViewAtBeginning();
    }

    // Shared centered popup window.
    Common.CenteredPopup {
        id: popup

        contentWidth: root.windowWidth
        contentHeight: root.windowHeight

        ColumnLayout {
            anchors.fill: parent
            spacing: Style.Theme.spacingMd

            // Title and number of shown binds.
            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                Common.CustomText {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: "󰌌  Keybindings"
                    font.pixelSize: Style.Theme.fontLarge
                    font.weight: Font.Bold
                    wrapMode: Text.NoWrap
                    elide: Text.ElideRight
                }

                Common.CustomText {
                    text: root.filteredBinds.length + " of " + root.service.binds.length + " binds"
                    variant: "secondary"
                    wrapMode: Text.NoWrap
                }

            }

            // Search field with list navigation.
            Common.SearchField {
                id: searchField

                Layout.fillWidth: true
                placeholder: "Search shortcuts or descriptions..."
                onTextEdited: root.query = searchField.text
                onMoveRequested: (direction) => {
                    return root.moveSelection(direction);
                }
                onAccepted: root.editKeybinds()
                onCancelled: root.close()
                // Left or Backspace with an empty search goes back.
                onKeyPressed: function(event) {
                    if (searchField.text === "" && (event.key === Qt.Key_Left)) {
                        root.goBack();
                        event.accepted = true;
                    }
                }
            }

            // Column headers, aligned with KeybindRow.
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Style.Theme.spacingMd
                Layout.rightMargin: Style.Theme.spacingMd
                spacing: Style.Theme.spacingLg

                Common.CustomText {
                    Layout.preferredWidth: root.shortcutWidth
                    text: "SHORTCUT"
                    variant: "caption"
                    font.bold: true
                    wrapMode: Text.NoWrap
                }

                Common.CustomText {
                    Layout.fillWidth: true
                    text: "DESCRIPTION"
                    variant: "caption"
                    font.bold: true
                    wrapMode: Text.NoWrap
                }

            }

            // Divider below the headers.
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Style.Theme.border
            }

            // Bind list with an overlaid empty state.
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: bindList

                    anchors.fill: parent
                    clip: true
                    spacing: Style.Theme.spacingXs
                    boundsBehavior: Flickable.StopAtBounds
                    model: popup.windowActive ? root.filteredBinds : []

                    delegate: KeybindRow {
                        required property var modelData
                        required property int index

                        width: bindList.width
                        shortcut: modelData.shortcut
                        description: modelData.description
                        submap: modelData.submap
                        searchQuery: root.query
                        shortcutWidth: root.shortcutWidth
                        selected: index === root.selectedIndex
                        onPointerEntered: root.selectedIndex = index
                        onActivated: root.editKeybinds()
                    }

                }

                // Loading, error and empty states.
                Common.CustomText {
                    anchors.centerIn: parent
                    text: root.service.loading && root.service.binds.length === 0 ? "Loading keybinds..." : root.service.error !== "" ? root.service.error : root.service.binds.length === 0 ? "No keybinds found" : "No matching keybinds"
                    variant: "secondary"
                    visible: root.filteredBinds.length === 0
                }

            }

            // Keyboard shortcut hints.
            Common.KeyHints {
                Layout.fillWidth: true
                leftText: "↑ ↓ Navigate  ·  ← Back"
                rightText: "Enter Edit keybinds.lua  ·  Esc Close"
            }

        }

    }

}
