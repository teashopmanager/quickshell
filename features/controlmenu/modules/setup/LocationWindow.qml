/**
 * LocationWindow.qml
 * ------------------------------------------------------------
 * Setup › System › Location: picks the place the weather is for, and keeps
 * the 10 latest places as a history.
 *
 * RESPONSIBILITY:
 * - Lists "My location (from IP)" and the saved places; typing filters them.
 * - Enter on "Search …" asks OpenStreetMap (through bar/modules/weather/yr.py)
 *   and lists what it found. Enter on a place uses it and saves it first in
 *   the history.
 * - Del (with an empty search) or a right click removes a saved place.
 * - Writes "weather": {place, places} to appearance.json; the bar's weather
 *   module follows it live.
 *
 * HOW TO MODIFY:
 * - CHANGE THE HISTORY LENGTH: maxPlaces.
 * - CHANGE THE SIZE: the keybinds size in appearance/WindowSizes.qml is reused.
 *
 * NOTE:
 * - Nominatim (OpenStreetMap) forbids search-as-you-type, so typing only
 *   filters saved places; the search runs on Enter. yr.py also keeps at
 *   least a second between requests and caches every search for a week.
 * - place missing in appearance.json = the IP location.
 */

import "../../../../ui" as Common
import "../../../../appearance" as Style
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // Emitted when the window wants the Control Menu back (Left / Esc / breadcrumb).
    signal backRequested()

    readonly property int maxPlaces: 10
    readonly property string yrScript: Qt.resolvedUrl("../../../../bar/modules/weather/yr.py").toString().replace("file://", "")
    readonly property var place: Style.Appearance.data.weather?.place ?? null
    readonly property var places: Style.Appearance.data.weather?.places ?? []
    property string query: ""
    // Search results and the text they belong to; editing the text hides them again.
    property var results: []
    property string resultsFor: ""
    property string searchError: ""
    property int selectedIndex: 0

    readonly property var rows: {
        const text = root.query.trim().toLowerCase();
        if (text === "")
            return [{
                "kind": "ip",
                "name": "My location",
                "detail": "From your IP address"
            }].concat(root.places.map((p) => {
                return Object.assign({
                    "kind": "saved"
                }, p);
            }));

        const saved = root.places.filter((p) => {
            return (p.name + " " + (p.detail || "")).toLowerCase().includes(text);
        }).map((p) => {
            return Object.assign({
                "kind": "saved"
            }, p);
        });
        if (root.resultsFor === root.query.trim())
            return saved.concat(root.results.filter((r) => {
                return !root.isSaved(r);
            }).map((r) => {
                return Object.assign({
                    "kind": "result"
                }, r);
            }));

        return saved.concat([{
            "kind": "search",
            "name": search.running ? "Searching…" : "Search \"" + root.query.trim() + "\"",
            "detail": root.searchError || "OpenStreetMap"
        }]);
    }
    readonly property var selectedRow: root.rows[root.selectedIndex]

    function samePlace(a, b) {
        return !!a && !!b && a.lat === b.lat && a.lon === b.lon;
    }

    function isSaved(p) {
        return root.places.some((s) => {
            return root.samePlace(s, p);
        });
    }

    function isCurrent(row) {
        return row.kind === "ip" ? !root.place : root.samePlace(row, root.place);
    }

    // Writes the whole weather group at once (one file write).
    function save(place, places) {
        const weather = Object.assign({
        }, Style.Appearance.data.weather || {
        });
        weather.place = place ?? undefined;
        weather.places = places;
        Style.Appearance.setValue("", "weather", weather);
    }

    function use(row) {
        if (row.kind === "ip") {
            root.save(null, root.places);
        } else {
            const picked = {
                "name": row.name,
                "detail": row.detail || "",
                "lat": row.lat,
                "lon": row.lon
            };
            const rest = root.places.filter((p) => {
                return !root.samePlace(p, picked);
            });
            root.save(picked, [picked].concat(rest).slice(0, root.maxPlaces));
        }
        searchField.clear();
        root.query = "";
        root.selectedIndex = 0;
    }

    function remove(row) {
        if (!row || row.kind !== "saved")
            return ;

        root.save(root.place, root.places.filter((p) => {
            return !root.samePlace(p, row);
        }));
        root.selectedIndex = Math.max(0, Math.min(root.selectedIndex, root.rows.length - 2));
    }

    function activate(row) {
        if (!row)
            return ;

        if (row.kind === "search") {
            if (!search.running) {
                root.searchError = "";
                search.text = root.query.trim();
                search.running = true;
            }
        } else {
            root.use(row);
        }
    }

    function moveSelection(direction) {
        root.selectedIndex = Math.max(0, Math.min(root.selectedIndex + direction, root.rows.length - 1));
        list.positionViewAtIndex(root.selectedIndex, ListView.Contain);
    }

    function open() {
        root.query = "";
        root.results = [];
        root.resultsFor = "";
        root.searchError = "";
        root.selectedIndex = 0;
        searchField.clear();
        popup.open();
        searchField.focusInput();
    }

    function close() {
        popup.close();
    }

    function back() {
        popup.close();
        root.backRequested();
    }

    // Asks yr.py (Nominatim) for places matching the text.
    Process {
        id: search

        property string text: ""

        command: ["python3", root.yrScript, "search", search.text]

        stdout: StdioCollector {
            onStreamFinished: {
                let data;
                try {
                    data = JSON.parse(text);
                } catch (error) {
                    root.searchError = "No answer from the search";
                    return ;
                }
                if (data.error) {
                    root.searchError = data.error;
                    return ;
                }
                root.results = data;
                root.resultsFor = search.text;
                if (data.length === 0)
                    root.searchError = "Nothing found";

            }
        }
    }

    Common.CenteredPopup {
        id: popup

        contentWidth: Style.WindowSizes.keybindsWidth
        contentHeight: Style.WindowSizes.keybindsHeight

        ColumnLayout {
            anchors.fill: parent
            spacing: Style.Theme.spacingMd

            Common.SearchField {
                id: searchField

                Layout.fillWidth: true
                Layout.preferredHeight: 52
                placeholder: "Search a place..."
                onTextEdited: {
                    root.query = searchField.text;
                    root.searchError = "";
                    root.selectedIndex = 0;
                }
                onMoveRequested: (direction) => {
                    return root.moveSelection(direction);
                }
                onAccepted: root.activate(root.selectedRow)
                onCancelled: root.back()
                onKeyPressed: function(event) {
                    if (searchField.text !== "")
                        return ;

                    if (event.key === Qt.Key_Left) {
                        root.back();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Delete) {
                        root.remove(root.selectedRow);
                        event.accepted = true;
                    }
                }
            }

            // Breadcrumb, click to go back.
            Item {
                Layout.fillWidth: true
                implicitHeight: crumb.implicitHeight

                RowLayout {
                    id: crumb

                    anchors.fill: parent
                    spacing: Style.Theme.spacingSm

                    Common.CustomText {
                        text: "‹"
                        color: Style.Theme.accent
                        font.pixelSize: Style.Theme.fontLarge
                        font.bold: true
                    }

                    Common.CustomText {
                        Layout.fillWidth: true
                        text: "Setup › System › Location"
                        font.bold: true
                        elide: Text.ElideRight
                    }

                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.back()
                }

            }

            ListView {
                id: list

                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: Style.Theme.spacingXs
                boundsBehavior: Flickable.StopAtBounds
                model: popup.windowActive ? root.rows : []

                delegate: Common.SelectableItem {
                    id: item

                    required property var modelData
                    required property int index

                    width: list.width
                    implicitHeight: content.implicitHeight + Style.Theme.spacingMd * 2
                    selected: item.index === root.selectedIndex
                    onClicked: {
                        root.selectedIndex = item.index;
                        root.activate(item.modelData);
                    }

                    RowLayout {
                        id: content

                        anchors.fill: parent
                        anchors.leftMargin: Style.Theme.spacingMd
                        anchors.rightMargin: Style.Theme.spacingMd
                        spacing: Style.Theme.spacingMd

                        Common.CustomText {
                            // ip = crosshair, saved = history, result = map marker, search = magnifier
                            text: ({
                                "ip": "\u{F01A4}",
                                "saved": "\u{F02DA}",
                                "result": "\u{F034E}",
                                "search": "\u{F0349}"
                            })[item.modelData.kind]
                            color: Style.Theme.accent
                            font.pixelSize: Style.Theme.iconMedium
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Common.CustomText {
                                Layout.fillWidth: true
                                text: item.modelData.name
                                font.bold: root.isCurrent(item.modelData)
                                elide: Text.ElideRight
                            }

                            Common.CustomText {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: item.modelData.detail || ""
                                variant: "secondary"
                                font.pixelSize: Style.Theme.fontSmall
                                elide: Text.ElideRight
                            }

                        }

                        Common.CustomText {
                            visible: root.isCurrent(item.modelData)
                            text: "✓ in use"
                            color: Style.Theme.accent
                            font.pixelSize: Style.Theme.fontSmall
                        }

                    }

                    // Right click removes a saved place.
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.RightButton
                        onClicked: root.remove(item.modelData)
                    }

                }

            }

            Common.KeyHints {
                Layout.fillWidth: true
                leftText: "↑ ↓ Navigate  ·  ← Back"
                rightText: "Enter Use  ·  Del Remove"
            }

        }

    }

}
