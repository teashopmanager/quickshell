/**
 * ConnectionDetails.qml
 * ------------------------------------------------------------
 * Displays technical information about the active network connection. Reuses
 * connection details provided by NetworkService.qml.
 *
 * HOW TO MODIFY:
 * - Set expandable to false to always display all details.
 * - Change the fields array to adjust displayed information.
 * - Modify spacing and padding to adjust the layout.
 * - To extend it:
 *     1. Expose new fields through network_backend.py.
 *     2. Store them in NetworkService.connectionDetails.
 *     3. Add corresponding entries to the fields array.
 *
 * NOTE:
 * - This component does not execute Python or nmcli.
 * - NetworkService.qml owns all connection data.
 */

import "../../../../../ui" as Common
import "../../../../../appearance" as Style
import QtQuick
import QtQuick.Layouts

Common.Card {
    id: root

    // Provides connection information from NetworkService.
    required property var network
    // Controls whether the details can be collapsed.
    property bool expandable: true
    // Stores the expanded state of the details card.
    property bool expanded: false
    // Provides a convenient reference to the current details.
    readonly property var details: network.connectionDetails || ({
    })
    // Checks whether a Wi-Fi connection is active.
    readonly property bool hasConnection: network.connectionType === "wifi" && network.connection !== ""
    // Determines whether the detail fields should be visible.
    readonly property bool showDetails: !expandable || expanded
    // Defines the information displayed in the details grid.
    readonly property var fields: [{
        "label": "SSID / Connection",
        "value": network.connection || "—"
    }, {
        "label": "Status",
        "value": hasConnection ? "Connected" : "Disconnected"
    }, {
        "label": "Security",
        "value": details.security || "—"
    }, {
        "label": "Frequency",
        "value": details.frequency || "—"
    }, {
        "label": "Signal",
        "value": details.signal || "—"
    }, {
        "label": "IPv4",
        "value": details.ip || "—"
    }, {
        "label": "Gateway",
        "value": details.gateway || "—"
    }, {
        "label": "DNS",
        "value": (details.dns || []).join(", ") || "—"
    }, {
        "label": "Interface",
        "value": details.device || network.wifiDevice || "—"
    }, {
        "label": "MAC",
        "value": details.mac || "—"
    }, {
        "label": "TX bitrate",
        "value": details.speed || "—"
    }]

    // Expands or collapses the connection details.
    function toggle() {
        if (expandable)
            expanded = !expanded;

    }

    // Adjusts the card height to its content.
    implicitHeight: content.implicitHeight + 24
    // Hides the card when no connection exists.
    visible: hasConnection
    outlined: false
    clickable: false

    // Arranges the header and connection information.
    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 12

        // Displays the section header and expansion indicator.
        Item {
            Layout.fillWidth: true
            implicitHeight: 22

            RowLayout {
                anchors.fill: parent
                spacing: 8

                Common.CustomText {
                    Layout.fillWidth: true
                    text: "Connection details"
                    variant: "secondary"
                    font.bold: true
                }

                Common.CustomText {
                    visible: root.expandable
                    text: root.expanded ? "▲" : "▼"
                    color: Style.Theme.accent
                    font.pixelSize: 11
                }

            }

            // Allows the user to expand or collapse the details.
            MouseArea {
                anchors.fill: parent
                enabled: root.expandable
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggle()
            }

        }

        // Displays the technical connection properties.
        GridLayout {
            Layout.fillWidth: true
            visible: root.showDetails
            columns: 2
            rowSpacing: 12
            columnSpacing: 12

            Repeater {
                model: root.fields

                delegate: ColumnLayout {
                    required property var modelData

                    Layout.fillWidth: true
                    spacing: 3

                    // Displays the property name.
                    Common.CustomText {
                        text: modelData.label
                        variant: "caption"
                    }

                    // Displays the property value.
                    Common.CustomText {
                        Layout.fillWidth: true
                        text: modelData.value
                        font.pixelSize: 11
                        wrapMode: Text.WrapAnywhere
                    }

                }

            }

        }

    }

}
