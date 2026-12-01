/**
 * TimezoneWindow.qml
 * ------------------------------------------------------------
 * Searchable window listing every timezone.
 *
 * RESPONSIBILITY:
 * - Opens in the shared CenteredPopup, like the keybinds window.
 * - Lists every timezone from datetime.sh list, the current one marked.
 * - Search words are matched separately: "stock" finds Europe/Stockholm,
 *   "america new" finds America/New_York.
 * - Enter or click sets the timezone (Quickshell then restarts).
 * - Pick mode (open(zone, true)): Enter or click only sends picked(zone)
 *   and changes nothing, e.g. to add a city to the bar's world clock.
 * - Left with an empty search goes back to the Control Menu.
 *
 * HOW TO MODIFY:
 * - Change the window size with windowWidth / windowHeight.
 * - Change the setting itself in datetime/datetime.sh.
 *
 * NOTE:
 * - Opened by DateTime.qml through open(current), and in pick mode by
 *   plugins/PluginSettings.qml (World clocks › Add city).
 */

import "../../../../appearance" as Style
import "../../../../ui" as Common
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // Path to datetime.sh (set by DateTime.qml).
    property string script: ""
    // Same size as the keybinds window, a bit narrower.
    readonly property int windowWidth: Math.round(Style.WindowSizes.keybindsWidth * 0.75)
    readonly property int windowHeight: Style.WindowSizes.keybindsHeight
    readonly property bool isOpen: popup.isOpen
    // Every timezone, e.g. "Europe/Stockholm".
    property var zones: []
    // The timezone in use when the window opened.
    property string current: ""
    // Pick mode: choosing only sends picked(zone), nothing is set.
    property bool pickOnly: false
    // Title in pick mode, e.g. "Add city".
    property string pickTitle: "Pick a time zone"
    // Current search text and selected row.
    property string query: ""
    property int selectedIndex: 0
    // Zones matching every word of the search ("_" counts as a space).
    readonly property var filteredZones: {
        const words = root.query.toLowerCase().split(/\s+/).filter((word) => {
            return word !== "";
        });
        if (words.length === 0)
            return root.zones;

        return root.zones.filter((zone) => {
            const haystack = zone.toLowerCase().replace(/_/g, " ");
            return words.every((word) => {
                return haystack.includes(word);
            });
        });
    }

    // Emitted when the user wants to go back to the Control Menu.
    signal backRequested()
    // Emitted in pick mode with the chosen zone ("Australia/Sydney").
    signal picked(string zone)

    // Opens the window with the current timezone selected; pick = true
    // only picks a zone (see pickOnly).
    function open(currentZone, pick) {
        root.pickOnly = pick === true;
        root.current = currentZone || "";
        root.query = "";
        searchField.clear();
        if (root.zones.length === 0 && !listProcess.running)
            listProcess.running = true;
        else
            root.selectCurrent();
        popup.open();
        searchField.focusInput();
    }

    function close() {
        popup.close();
    }

    // Selects the timezone in use, so the list starts there.
    function selectCurrent() {
        const index = root.filteredZones.indexOf(root.current);
        root.selectedIndex = Math.max(0, index);
        zoneList.positionViewAtIndex(root.selectedIndex, ListView.Center);
    }

    // Moves the selection without wrapping around.
    function moveSelection(direction) {
        const count = root.filteredZones.length;
        if (count === 0)
            return ;

        root.selectedIndex = Math.max(0, Math.min(root.selectedIndex + direction, count - 1));
        zoneList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
    }

    // Sets the selected timezone and closes the window.
    function choose() {
        const zone = root.filteredZones[root.selectedIndex];
        if (!zone)
            return ;

        root.close();
        if (root.pickOnly) {
            root.picked(zone);
            return ;
        }
        console.log("TimezoneWindow: setting", zone, "with", root.script);
        if (zone === root.current || setProcess.running)
            return ;

        setProcess.command = [root.script, "timezone", zone];
        setProcess.running = true;
    }

    function goBack() {
        root.close();
        root.backRequested();
    }

    onQueryChanged: {
        root.selectedIndex = 0;
        zoneList.positionViewAtBeginning();
    }

    // Reads every timezone once.
    Process {
        id: listProcess

        command: [root.script, "list"]

        stdout: StdioCollector {
            onStreamFinished: {
                root.zones = text.split("\n").filter((line) => {
                    return line.trim() !== "";
                });
                Qt.callLater(root.selectCurrent);
            }
        }

    }

    // Sets the timezone; shows a notification if it fails.
    Process {
        id: setProcess

        onExited: (code) => {
            console.log("TimezoneWindow: datetime.sh exited with", code);
            if (code !== 0)
                Quickshell.execDetached(["notify-send", "-a", "Date & Time", "Could not set the timezone", setErrors.text.trim() || "datetime.sh exited with " + code]);

        }

        stderr: StdioCollector {
            id: setErrors
        }

    }

    Common.CenteredPopup {
        id: popup

        contentWidth: root.windowWidth
        contentHeight: root.windowHeight

        ColumnLayout {
            anchors.fill: parent
            spacing: Style.Theme.spacingMd

            // Title and the timezone in use.
            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                Common.CustomText {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: "\u{F01E7}  " + (root.pickOnly ? root.pickTitle : "Timezone")
                    font.pixelSize: Style.Theme.fontLarge
                    font.weight: Font.Bold
                    wrapMode: Text.NoWrap
                    elide: Text.ElideRight
                }

                Common.CustomText {
                    text: root.current
                    variant: "secondary"
                    wrapMode: Text.NoWrap
                }

            }

            Common.SearchField {
                id: searchField

                Layout.fillWidth: true
                placeholder: "Search cities or regions..."
                onTextEdited: root.query = searchField.text
                onMoveRequested: (direction) => {
                    return root.moveSelection(direction);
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

            // The list, with an overlaid empty state.
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ListView {
                    id: zoneList

                    anchors.fill: parent
                    clip: true
                    spacing: Style.Theme.spacingXs
                    boundsBehavior: Flickable.StopAtBounds
                    model: popup.windowActive ? root.filteredZones : []

                    delegate: Common.SelectableItem {
                        id: row

                        required property string modelData
                        required property int index
                        readonly property var parts: modelData.split("/")
                        readonly property bool isCurrent: modelData === root.current

                        width: zoneList.width
                        implicitHeight: Math.max(40, cityText.implicitHeight + Style.Theme.spacingSm * 2)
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

                            // City, e.g. "Stockholm" or "New York".
                            Common.CustomText {
                                id: cityText

                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                text: row.parts[row.parts.length - 1].replace(/_/g, " ")
                                font.bold: row.isCurrent
                                wrapMode: Text.NoWrap
                                elide: Text.ElideRight
                            }

                            // Region, e.g. "Europe" or "America › Argentina".
                            Common.CustomText {
                                text: row.parts.slice(0, -1).join(" › ").replace(/_/g, " ")
                                variant: "secondary"
                                wrapMode: Text.NoWrap
                            }

                            // Marks the timezone in use.
                            Common.CustomText {
                                text: "\u{F012C}"
                                color: Style.Theme.accent
                                visible: row.isCurrent
                            }

                        }

                    }

                }

                Common.CustomText {
                    anchors.centerIn: parent
                    text: listProcess.running ? "Loading timezones..." : root.zones.length === 0 ? "No timezones found" : "No matching timezones"
                    variant: "secondary"
                    visible: root.filteredZones.length === 0
                }

            }

            Common.KeyHints {
                Layout.fillWidth: true
                leftText: "↑ ↓ Navigate  ·  ← Back"
                rightText: (root.pickOnly ? "Enter Pick" : "Enter Set timezone") + "  ·  Esc Close"
            }

        }

    }

}
