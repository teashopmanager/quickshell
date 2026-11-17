/**
 * AppLauncher.qml
 * ------------------------------------------------------------
 * Minimal application launcher for Quickshell.
 *
 * RESPONSIBILITY:
 * - Displays a searchable list of installed applications.
 * - Uses AppService.qml for searching and launching.
 * - Supports keyboard and mouse navigation.
 * - Opens in the shared CenteredPopup.
 * - Closes after launching an application.
 * - Takes its size from appearance/WindowSizes.qml.
 *
 * HOW TO MODIFY:
 * - Change the window dimensions:
 * - Change appLauncherWidth and appLauncherHeight in
 *   appearance/WindowSizes.qml.
 * - Change the number of results:
 * - Update AppService.maxResults.
 * - Change the application item appearance:
 * - Modify components/AppItem.qml.
 * - Change the search behavior:
 * - Modify AppService.qml.
 * - Change the hide keys (Ctrl+H hide/unhide, Tab hidden view):
 * - Modify handleKey().
 * - Change the window, shadow, search field or hints:
 * - Modify ui/CenteredPopup.qml, ui/SearchField.qml
 *   or ui/KeyHints.qml.
 *
 * NOTE:
 * - Requires AppService.qml and components/AppItem.qml.
 * - Hidden apps are saved in state/hidden-apps.json (see AppService.qml).
 * - The shared Theme singleton controls colors, typography and effects
 *   (themes/<id>/theme.json and appearance/Appearance.qml).
 */

import "../../ui" as Common
import "../../appearance" as Style
import "./components" as LauncherComponents
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // App Launcher size, set in appearance/WindowSizes.qml.
    readonly property int launcherWidth: Style.WindowSizes.appLauncherWidth
    readonly property int launcherHeight: Style.WindowSizes.appLauncherHeight
    // Currently selected search result.
    property int selectedIndex: 0

    // Opens the launcher and focuses the search field.
    function open() {
        appService.showHidden = false;
        appService.refresh();
        root.selectedIndex = 0;
        appService.query = "";
        searchField.clear();
        popup.open();
        searchField.focusInput();
    }

    // Closes the launcher.
    function close() {
        popup.close();
    }

    // Toggles launcher visibility.
    function toggle() {
        if (popup.isOpen)
            root.close();
        else
            root.open();
    }

    // Moves the selection without wrapping around the list.
    function moveSelection(direction) {
        const count = appService.results.length;
        if (count === 0)
            return ;

        root.selectedIndex = Math.max(0, Math.min(root.selectedIndex + direction, count - 1));
        resultsList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
    }

    // Launches the currently selected application.
    function launchSelected() {
        const application = appService.results[root.selectedIndex];
        if (!application)
            return ;

        appService.launch(application);
        root.close();
    }

    // Ctrl+H hides/unhides the selected app, Tab switches between all and hidden apps.
    function handleKey(event) {
        if (event.key === Qt.Key_H && (event.modifiers & Qt.ControlModifier)) {
            appService.toggleHidden(appService.results[root.selectedIndex]);
            event.accepted = true;
        } else if (event.key === Qt.Key_Tab) {
            appService.showHidden = !appService.showHidden;
            root.selectedIndex = 0;
            event.accepted = true;
        }
    }

    // Application discovery and fuzzy search.
    AppService {
        id: appService

        maxResults: 100
    }

    // Resets selection whenever the search changes.
    Connections {
        function onQueryChanged() {
            root.selectedIndex = 0;
        }

        // Keeps the selection inside the list after an app was hidden.
        function onResultsChanged() {
            root.selectedIndex = Math.max(0, Math.min(root.selectedIndex, appService.results.length - 1));
        }

        target: appService
    }

    // External launcher controls.
    IpcHandler {
        target: "launcher"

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

        contentWidth: root.launcherWidth
        contentHeight: root.launcherHeight

        // Main launcher layout.
        ColumnLayout {
            anchors.fill: parent
            spacing: Style.Theme.spacingMd

            // Search field with list navigation.
            Common.SearchField {
                id: searchField

                Layout.fillWidth: true
                placeholder: appService.showHidden ? "Search hidden applications..." : "Search applications..."
                onTextEdited: appService.query = searchField.text
                onKeyPressed: (event) => {
                    return root.handleKey(event);
                }
                onMoveRequested: (direction) => {
                    return root.moveSelection(direction);
                }
                onAccepted: root.launchSelected()
                onCancelled: root.close()
            }

            // Search results with an overlaid empty state.
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: resultsList

                    anchors.fill: parent
                    clip: true
                    spacing: Style.Theme.spacingXs
                    boundsBehavior: Flickable.StopAtBounds
                    model: appService.results

                    delegate: LauncherComponents.AppItem {
                        required property var modelData
                        required property int index

                        width: resultsList.width
                        appName: modelData.name || ""
                        appIcon: modelData.icon || ""
                        selected: index === root.selectedIndex
                        searchQuery: appService.query
                        onActivated: {
                            appService.launch(modelData);
                            root.close();
                        }
                    }

                }

                // Loading, error and empty states.
                Common.CustomText {
                    anchors.centerIn: parent
                    text: appService.loading ? "Loading applications..." : appService.error !== "" ? appService.error : appService.showHidden ? "No hidden applications" : "No applications found"
                    variant: "secondary"
                    visible: appService.loading || appService.error !== "" || appService.results.length === 0
                }

            }

            // Keyboard shortcut hints.
            Common.KeyHints {
                Layout.fillWidth: true
                leftText: appService.showHidden ? "Ctrl+H Unhide  ·  Tab All apps" : "Ctrl+H Hide  ·  Tab Hidden"
                rightText: "Enter Launch  ·  Esc Close"
            }

        }

    }

}
