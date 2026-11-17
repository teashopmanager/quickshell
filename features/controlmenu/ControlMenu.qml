/**
 * ControlMenu.qml
 * ------------------------------------------------------------
 * Window and layout for the keyboard-driven Control Menu.
 *
 * RESPONSIBILITY:
 * - Displays the search field, a breadcrumb in submenus and the entries.
 * - Uses the same layout for the root menu and every submenu.
 * - Handles keyboard and mouse navigation and the selected row.
 * - Opens and closes the shared CenteredPopup.
 * - Takes its size from appearance/WindowSizes.qml.
 *
 * KEYS:
 * - Up / Down, Ctrl+P / Ctrl+N   Move the selection
 * - Enter                         Open the selected entry
 * - Right (empty search)          Enter the selected submenu
 * - Backspace or Left (empty search), Esc in a submenu   Go back
 * - Esc at the root               Close the menu
 *
 * HOW TO MODIFY:
 * - Add modules, submenus or change search behavior:
 * - Edit ControlMenuService.qml and the files in modules/.
 *   This file never needs to change.
 * - Change the window dimensions:
 * - Change controlMenuWidth and controlMenuHeight in
 *   appearance/WindowSizes.qml.
 * - Change the entry appearance:
 * - Modify components/MenuItem.qml.
 *
 * NOTE:
 * - Open and close through ControlMenuService, not this file.
 * - This file reacts to ControlMenuService.isOpen and navStack.
 * - The shared Theme singleton controls colors and effects.
 */

import "../../appearance" as Style
import "../../ui" as Common
import "./components" as MenuComponents
import QtQuick
import QtQuick.Layouts
import Quickshell

Scope {
    id: root

    // Shared Control Menu logic and state.
    readonly property var service: ControlMenuService
    // Control Menu size, set in appearance/WindowSizes.qml.
    readonly property int menuWidth: Style.WindowSizes.controlMenuWidth
    readonly property int menuHeight: Style.WindowSizes.controlMenuHeight
    // Currently selected entry. Only the view needs this.
    property int selectedIndex: 0
    // The entry under the selection, or undefined.
    readonly property var selectedEntry: root.service.filteredEntries[root.selectedIndex]
    // Scroll position kept when the entries are rebuilt in place (a toggle). -1 = start at the top.
    property real keepY: -1

    // Remembers where the list is, then runs the entry.
    function activate(entry) {
        root.keepY = entryList.contentY;
        root.service.activate(entry);
    }

    // Puts the list back where it was after the model was replaced.
    function restoreScroll() {
        if (root.keepY < 0)
            return ;

        entryList.forceLayout();
        const maxY = Math.max(0, entryList.contentHeight - entryList.height);
        entryList.contentY = Math.min(root.keepY, maxY);
    }

    // Moves the selection without wrapping around the list.
    function moveSelection(direction) {
        const count = root.service.filteredEntries.length;
        if (count === 0)
            return ;

        root.selectedIndex = Math.max(0, Math.min(root.selectedIndex + direction, count - 1));
        entryList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
        root.keepY = entryList.contentY;
    }

    // Opens the currently selected entry.
    function activateSelected() {
        root.activate(root.selectedEntry);
    }

    // Starts over at the top of the list (new menu, new search, menu opened).
    function resetSelection() {
        root.selectedIndex = 0;
        root.keepY = -1;
        entryList.positionViewAtBeginning();
    }

    // Reacts to the service opening, closing, navigating and searching.
    Connections {
        function onIsOpenChanged() {
            if (root.service.isOpen) {
                root.resetSelection();
                searchField.clear();
                popup.open();
                searchField.focusInput();
            } else {
                popup.close();
            }
        }

        function onNavStackChanged() {
            root.resetSelection();
            searchField.clear();
        }

        function onQueryChanged() {
            root.resetSelection();
        }

        target: root.service
    }

    // Shared centered popup window.
    Common.CenteredPopup {
        id: popup

        // Opened often: keep the window, so it opens instantly.
        keepLoaded: true

        contentWidth: root.menuWidth
        contentHeight: root.menuHeight

        // Main menu layout, shared by the root menu and submenus.
        ColumnLayout {
            anchors.fill: parent
            spacing: Style.Theme.spacingMd

            // Search field with list navigation.
            Common.SearchField {
                id: searchField

                Layout.fillWidth: true
                Layout.preferredHeight: 52
                placeholder: root.service.atRoot ? "Search everything..." : "Search " + root.service.currentTitle + "..."
                onTextEdited: root.service.query = searchField.text
                onMoveRequested: (direction) => {
                    return root.moveSelection(direction);
                }
                onAccepted: root.activateSelected()
                // Esc goes back in a submenu and closes at the root.
                onCancelled: {
                    if (!root.service.back())
                        root.service.close();

                }
                // Back and forward through submenus while the search is empty.
                // Right only enters submenus; windows and actions open with Enter.
                onKeyPressed: function(event) {
                    if (searchField.text !== "")
                        return ;

                    if (event.key === Qt.Key_Left) {
                        if (root.service.back())
                            event.accepted = true;

                    } else if (event.key === Qt.Key_Right && root.selectedEntry && root.selectedEntry.isSubmenu) {
                        root.service.enter(root.selectedEntry);
                        event.accepted = true;
                    }
                }
            }

            // Breadcrumb shown inside submenus. Click to go back.
            Item {
                Layout.fillWidth: true
                implicitHeight: breadcrumbRow.implicitHeight
                visible: !root.service.atRoot

                RowLayout {
                    id: breadcrumbRow

                    anchors.fill: parent
                    spacing: Style.Theme.spacingSm

                    Common.CustomText {
                        text: "‹"
                        color: Style.Theme.accent
                        font.pixelSize: Style.Theme.fontLarge
                        font.bold: true
                        wrapMode: Text.NoWrap
                    }

                    Common.CustomText {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: root.service.breadcrumb
                        font.bold: true
                        wrapMode: Text.NoWrap
                        elide: Text.ElideRight
                    }

                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.service.back()
                }

            }

            // Entry list with an overlaid empty state.
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: entryList

                    anchors.fill: parent
                    clip: true
                    spacing: Style.Theme.spacingXs
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.service.filteredEntries
                    onModelChanged: Qt.callLater(root.restoreScroll)
                    onMovementEnded: root.keepY = contentY

                    delegate: MenuComponents.MenuItem {
                        required property var modelData
                        required property int index

                        width: entryList.width
                        icon: modelData.icon
                        image: modelData.image
                        preview: modelData.preview
                        label: modelData.label
                        description: modelData.subtitle
                        hint: modelData.hint
                        checked: modelData.checked
                        hasSubmenu: modelData.isSubmenu
                        tintName: modelData.tint
                        swatch: modelData.swatch
                        current: modelData.current
                        selected: index === root.selectedIndex
                        onPointerEntered: root.selectedIndex = index
                        onActivated: root.service.activate(modelData)
                    }

                }

                // Shown when there is nothing to list.
                Common.CustomText {
                    anchors.centerIn: parent
                    text: root.service.entries.length === 0 ? "No modules yet" : "No results"
                    variant: "secondary"
                    visible: root.service.filteredEntries.length === 0
                }

            }

            // Keyboard shortcut hints.
            Common.KeyHints {
                Layout.fillWidth: true
                leftText: root.service.atRoot ? "↑ ↓ Navigate" : "↑ ↓ Navigate  ·  ← Back"
                rightText: root.service.atRoot ? "Enter Open  ·  Esc Close" : "Enter Open  ·  Esc Back"
            }

        }

    }

}
