/**
 * NotificationWindow.qml
 * ------------------------------------------------------------
 * Keyboard-driven Notification Center window, opened from Control Menu ›
 * Trigger › Notifications or the bar's dnd module (right click).
 *
 * RESPONSIBILITY:
 * - Header with the number of notifications.
 * - Two buttons on top: Do Not Disturb and Clear all.
 * - Search field that filters on app, title and text.
 * - Notification history grouped by app, newest group first.
 * - Enter runs the notification's default action (opens its app)
 *   and closes it; Delete closes the selected one.
 *
 * KEYS:
 * - Up / Down, Ctrl+P / Ctrl+N    Select a notification
 * - Enter                         Open (default action) and close it
 * - Delete                        Dismiss the selected notification
 * - Ctrl+D                        Do Not Disturb on / off
 * - Ctrl+Delete                   Clear all
 * - Left (empty search)           Back to the Control Menu
 * - Esc                           Close
 *
 * HOW TO MODIFY:
 * - Change how a notification looks in the "Notification card" part.
 * - Change grouping in groupedRows (one header row per app).
 * - Change how many notifications are kept with historyLimit in
 *   services/NotificationService.qml.
 * - Change the size in state/appearance.json:
 *   "popups": { "notificationCenter": { "width": 560, "height": 640 } }
 *   (updates live, no restart needed).
 *
 * NOTE:
 * - Reads everything from services/NotificationService.qml; the
 *   popups themselves live in features/notifications/.
 * - Delete always dismisses, so it does not delete text forward in
 *   the search field (Backspace still works).
 * - The age text ("5 min") updates every 30 seconds while open.
 */

import "../../../../appearance" as Style
import "../../../../services" as Services
import "../../../../ui" as Common
import QtQuick
import QtQuick.Layouts
import Quickshell

Scope {
    id: root

    // Window size, excluding the shadow: "notificationCenter" in "popups" in
    // state/appearance.json, see appearance/WindowSizes.qml (default 560 x 640).
    property int windowWidth: Style.WindowSizes.notificationCenterWidth
    property int windowHeight: Style.WindowSizes.notificationCenterHeight
    // Search text, lowercase.
    property string query: ""
    // Selected notification, an index into selectable.
    property int selectedIndex: 0
    // Current time, so ages ("5 min") update while open.
    property real now: Date.now()
    // Indicates whether the window is open.
    readonly property bool isOpen: popup.isOpen

    readonly property var service: Services.NotificationService
    readonly property int count: root.service.history.length
    // History filtered by the search text, newest first.
    readonly property var filtered: root.service.history.filter((notification) => {
        if (root.query === "")
            return true;

        const text = [notification.appName, notification.summary, notification.body].join(" ").toLowerCase();
        return text.includes(root.query);
    })
    // Rows shown in the list: one header per app, then its notifications.
    // Groups are ordered by their newest notification.
    // Each row: { kind: "header", app, count } or
    //           { kind: "item", notification, index } (index into selectable).
    readonly property var groupedRows: {
        const order = [];
        const groups = {
        };
        root.filtered.forEach((notification) => {
            const app = notification.appName || "Other";
            if (!groups[app]) {
                groups[app] = [];
                order.push(app);
            }
            groups[app].push(notification);
        });
        let index = 0;
        return order.reduce((rows, app) => {
            const header = [{
                "kind": "header",
                "app": app,
                "count": groups[app].length
            }];
            const items = groups[app].map((notification) => {
                return {
                    "kind": "item",
                    "notification": notification,
                    "index": index++
                };
            });
            return rows.concat(header, items);
        }, []);
    }
    // Notifications in display order (what Up / Down moves through).
    readonly property var selectable: root.groupedRows.filter((row) => {
        return row.kind === "item";
    }).map((row) => {
        return row.notification;
    })
    // The selected notification, or null.
    readonly property var selected: root.selectable[root.selectedIndex] || null

    // Emitted when the user wants to go back to the Control Menu.
    signal backRequested()

    // Opens the window with an empty search.
    function open() {
        root.query = "";
        root.selectedIndex = 0;
        root.now = Date.now();
        searchField.clear();
        popup.open();
        searchField.focusInput();
    }

    // Closes the window.
    function close() {
        popup.close();
    }

    // Toggles the window (IPC and keybinds).
    function toggle() {
        if (root.isOpen)
            root.close();
        else
            root.open();
    }

    // Closes the window and asks to return to the Control Menu.
    function goBack() {
        root.close();
        root.backRequested();
    }

    // Moves the selection without wrapping around.
    function moveSelection(direction) {
        const total = root.selectable.length;
        if (total === 0)
            return ;

        root.selectedIndex = Math.max(0, Math.min(root.selectedIndex + direction, total - 1));
        Qt.callLater(root.scrollToSelected);
    }

    // Opens the selected notification's app and closes the window.
    function activateSelected() {
        if (!root.selected)
            return ;

        const notification = root.selected;
        root.close();
        root.service.activate(notification);
    }

    // Closes the selected notification; the window stays open.
    function dismissSelected() {
        if (root.selected)
            root.service.dismiss(root.selected);

    }

    // Scrolls the list so the selected card is visible.
    function scrollToSelected() {
        let item = null;
        for (let i = 0; i < rowRepeater.count; i++) {
            const candidate = rowRepeater.itemAt(i);
            if (candidate && candidate.itemIndex === root.selectedIndex) {
                item = candidate;
                break;
            }
        }
        if (!item)
            return ;

        const top = item.mapToItem(listFlick.contentItem, 0, 0).y;
        const bottom = top + item.height;
        if (top < listFlick.contentY)
            listFlick.contentY = Math.max(0, top - Style.Theme.spacingXl);
        else if (bottom > listFlick.contentY + listFlick.height)
            listFlick.contentY = bottom - listFlick.height + Style.Theme.spacingSm;
    }

    // Keeps the selection inside the list when notifications disappear.
    onSelectableChanged: {
        if (root.selectedIndex >= root.selectable.length)
            root.selectedIndex = Math.max(0, root.selectable.length - 1);

    }

    // Updates the ages while the window is open.
    Timer {
        interval: 30000
        repeat: true
        running: popup.isOpen
        onTriggered: root.now = Date.now()
    }

    // Shared centered popup window.
    Common.CenteredPopup {
        id: popup

        contentWidth: root.windowWidth
        contentHeight: root.windowHeight

        ColumnLayout {
            anchors.fill: parent
            spacing: Style.Theme.spacingMd

            // Header: title and count.
            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingMd

                Common.PageHeader {
                    title: (root.service.doNotDisturb ? "󰂛" : "󰂚") + "  Notifications"
                }

                Item {
                    Layout.fillWidth: true
                }

                Common.CustomText {
                    text: root.count === 0 ? "None" : root.count === 1 ? "1 notification" : root.count + " notifications"
                    variant: "secondary"
                }

            }

            // Buttons: Do Not Disturb and Clear all.
            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                Common.Card {
                    id: dndButton

                    readonly property color textColor: root.service.doNotDisturb ? Style.Theme.error : Style.Theme.textSecondary

                    Layout.preferredHeight: 32
                    Layout.preferredWidth: dndText.implicitWidth + Style.Theme.spacingLg * 2
                    clickable: true
                    color: root.service.doNotDisturb ? Style.Theme.tint(Style.Theme.surface, Style.Theme.error, 0.18) : Style.Theme.surface
                    onClicked: root.service.setDoNotDisturb(!root.service.doNotDisturb)

                    Common.CustomText {
                        id: dndText

                        anchors.centerIn: parent
                        text: (root.service.doNotDisturb ? "󰂛  Do Not Disturb on" : "󰂚  Do Not Disturb off")
                        color: dndButton.textColor
                    }

                }

                Common.Card {
                    Layout.preferredHeight: 32
                    Layout.preferredWidth: clearText.implicitWidth + Style.Theme.spacingLg * 2
                    clickable: root.count > 0
                    color: Style.Theme.surface
                    onClicked: root.service.clearAll()

                    Common.CustomText {
                        id: clearText

                        anchors.centerIn: parent
                        text: "󰎟  Clear all"
                        color: root.count > 0 ? Style.Theme.textSecondary : Style.Theme.border
                    }

                }

                Item {
                    Layout.fillWidth: true
                }

            }

            Common.SearchField {
                id: searchField

                Layout.fillWidth: true
                placeholder: "Search notifications..."
                onTextEdited: {
                    root.query = searchField.text.trim().toLowerCase();
                    root.selectedIndex = 0;
                    listFlick.contentY = 0;
                }
                onMoveRequested: (direction) => {
                    return root.moveSelection(direction);
                }
                onAccepted: root.activateSelected()
                onCancelled: root.close()
                onKeyPressed: function(event) {
                    const ctrl = event.modifiers & Qt.ControlModifier;
                    if (event.key === Qt.Key_Left && searchField.text === "") {
                        root.goBack();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Delete && ctrl) {
                        root.service.clearAll();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Delete) {
                        root.dismissSelected();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_D && ctrl) {
                        root.service.setDoNotDisturb(!root.service.doNotDisturb);
                        event.accepted = true;
                    }
                }
            }

            // Grouped notification list.
            Common.CustomFlickable {
                id: listFlick

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                clip: true
                contentWidth: width
                contentHeight: listColumn.implicitHeight

                ColumnLayout {
                    id: listColumn

                    width: listFlick.width
                    spacing: Style.Theme.spacingXs

                    Repeater {
                        id: rowRepeater

                        model: popup.windowActive ? root.groupedRows : []

                        delegate: Item {
                            id: rowItem

                            required property var modelData
                            readonly property bool isHeader: modelData.kind === "header"
                            // Index into root.selectable, or -1 for headers.
                            readonly property int itemIndex: isHeader ? -1 : modelData.index

                            Layout.fillWidth: true
                            implicitHeight: isHeader ? headerRow.implicitHeight + Style.Theme.spacingMd : card.height

                            // Group header: app name and count.
                            RowLayout {
                                id: headerRow

                                visible: rowItem.isHeader
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: Style.Theme.spacingSm
                                anchors.rightMargin: Style.Theme.spacingSm

                                Common.CustomText {
                                    Layout.fillWidth: true
                                    text: rowItem.isHeader ? rowItem.modelData.app : ""
                                    variant: "caption"
                                    color: Style.Theme.textSecondary
                                    font.bold: true
                                }

                                Common.CustomText {
                                    text: rowItem.isHeader ? rowItem.modelData.count : ""
                                    variant: "caption"
                                    color: Style.Theme.textSecondary
                                }

                            }

                            // Notification card.
                            Common.Card {
                                id: card

                                readonly property var notification: rowItem.isHeader ? null : rowItem.modelData.notification
                                readonly property string iconSource: notification ? root.service.iconFor(notification) : ""

                                visible: !rowItem.isHeader
                                width: parent.width
                                height: rowItem.isHeader ? 0 : cardContent.implicitHeight + Style.Theme.spacingMd * 2
                                outlined: false
                                clickable: true
                                color: root.selectedIndex === rowItem.itemIndex ? Style.Theme.surfaceHover : Style.Theme.surface
                                onClicked: {
                                    root.selectedIndex = rowItem.itemIndex;
                                    root.activateSelected();
                                }

                                RowLayout {
                                    id: cardContent

                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.leftMargin: Style.Theme.spacingMd
                                    anchors.rightMargin: Style.Theme.spacingMd
                                    spacing: Style.Theme.spacingMd

                                    // App icon, or a bell when there is none.
                                    Item {
                                        Layout.preferredWidth: Style.Theme.iconLarge
                                        Layout.preferredHeight: Style.Theme.iconLarge
                                        Layout.alignment: Qt.AlignTop

                                        Image {
                                            anchors.fill: parent
                                            visible: card.iconSource !== ""
                                            source: card.iconSource
                                            sourceSize.width: width * 2
                                            sourceSize.height: height * 2
                                            fillMode: Image.PreserveAspectFit
                                            asynchronous: true
                                        }

                                        Common.CustomText {
                                            anchors.centerIn: parent
                                            visible: card.iconSource === ""
                                            text: "󰂚"
                                            color: Style.Theme.accent
                                            font.pixelSize: Style.Theme.iconMedium
                                        }

                                    }

                                    // Title and body.
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2

                                        Common.CustomText {
                                            Layout.fillWidth: true
                                            text: card.notification ? (card.notification.summary || card.notification.appName || "Notification") : ""
                                            elide: Text.ElideRight
                                        }

                                        Common.CustomText {
                                            Layout.fillWidth: true
                                            visible: text !== ""
                                            text: card.notification ? (card.notification.body || "").replace(/\s+/g, " ") : ""
                                            variant: "secondary"
                                            wrapMode: Text.WordWrap
                                            maximumLineCount: 2
                                            elide: Text.ElideRight
                                        }

                                    }

                                    // Age and dismiss button.
                                    ColumnLayout {
                                        Layout.alignment: Qt.AlignTop
                                        spacing: 2

                                        Common.CustomText {
                                            Layout.alignment: Qt.AlignRight
                                            text: card.notification ? root.service.ageText(card.notification, root.now) : ""
                                            variant: "caption"
                                            color: Style.Theme.textSecondary
                                        }

                                        Common.CustomText {
                                            Layout.alignment: Qt.AlignRight
                                            text: "󰅖"
                                            color: closeArea.containsMouse ? Style.Theme.error : Style.Theme.textSecondary

                                            MouseArea {
                                                id: closeArea

                                                anchors.fill: parent
                                                anchors.margins: -4
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    if (card.notification)
                                                        root.service.dismiss(card.notification);

                                                }
                                            }

                                        }

                                    }

                                }

                            }

                        }

                    }

                    // Empty states.
                    Common.CustomText {
                        Layout.fillWidth: true
                        Layout.topMargin: Style.Theme.spacingLg
                        visible: root.selectable.length === 0
                        horizontalAlignment: Text.AlignHCenter
                        text: root.count === 0 ? "No notifications" : "No notifications match \"" + root.query + "\""
                        variant: "secondary"
                    }

                }

            }

            // Keyboard shortcut hints.
            Common.KeyHints {
                Layout.fillWidth: true
                leftText: "↑↓ Select  ·  Del Dismiss  ·  Ctrl+D DND  ·  Ctrl+Del Clear all"
                rightText: "Enter Open  ·  ← Back  ·  Esc Close"
            }

        }

    }

}
