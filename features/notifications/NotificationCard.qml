/**
 * NotificationCard.qml
 * ------------------------------------------------------------
 * One notification popup.
 *
 * RESPONSIBILITY:
 * - Shows the icon, app name, time, summary, body and actions.
 * - Uses the sender's image (e.g. a Signal avatar) when there is
 *   one, otherwise the app's icon, otherwise a bell glyph.
 * - A sender can pick a Nerd Font glyph with the hint
 *   x-quickshell-glyph, e.g.
 *     notify-send -h "string:x-quickshell-glyph:󰏓" "Installed"
 *   The value "none" hides the icon box.
 * - Counts down with a thin line under the content and hides
 *   itself when the time is up. Hovering pauses the countdown.
 * - Click runs the app's default action (often opening the chat)
 *   and closes the notification; right click just closes it.
 *
 * HOW TO MODIFY:
 * - Change iconSize, bodyLines and showProgress under
 *   "notifications" in state/appearance.json.
 * - Colors, rounding, font and text sizes follow the theme.
 *
 * NOTE:
 * - Critical notifications get a red border and icon (Theme.error)
 *   and no countdown; others use the theme's blue (Theme.info).
 * - The countdown line sits inside the padding with round ends,
 *   so it never crosses the rounded corners.
 * - The body is shown as plain text, at most bodyLines lines.
 */

import "../../ui" as Common
import "../../services" as Services
import "../../appearance" as Style
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications

Rectangle {
    id: root

    // The notification shown by this card.
    required property var notification
    // Size of the icon box.
    property int iconSize: Services.NotificationService.iconSize
    // Most lines of body text.
    property int bodyLines: Services.NotificationService.bodyLines
    // Shows the countdown line.
    readonly property bool showCountdown: Services.NotificationService.showProgress && root.lifetime > 0
    // How long the card stays, in ms; 0 means until clicked.
    readonly property int lifetime: Services.NotificationService.lifetime(notification)
    readonly property bool critical: notification.urgency === NotificationUrgency.Critical
    // Icon from the app, its desktop entry or its name.
    readonly property string appIconSource: Services.NotificationService.iconFor(notification)
    // Glyph chosen by the sender through the x-quickshell-glyph hint.
    readonly property string glyph: {
        const hints = notification.hints || {
        };
        const value = hints["x-quickshell-glyph"];
        return typeof value === "string" ? value : "";
    }
    // The notification's own image, e.g. a contact's avatar.
    readonly property string imageSource: {
        const image = notification.image || "";
        return image.startsWith("/") ? "file://" + image : image;
    }
    // Time the notification arrived.
    readonly property date arrived: new Date()
    // Updates the "2 min" text.
    property date now: new Date()
    // Part of the lifetime left, from 1 to 0.
    property real remaining: 1

    // Returns "now", "2 min" or "1 h" since the notification arrived.
    function age() {
        const minutes = Math.floor((root.now - root.arrived) / 60000);
        if (minutes < 1)
            return "now";

        if (minutes < 60)
            return minutes + " min";

        return Math.floor(minutes / 60) + " h";
    }

    implicitHeight: content.implicitHeight + Style.Theme.spacingMd * 2 + (root.showCountdown ? countdown.height + Style.Theme.spacingSm : 0)
    radius: Style.Theme.radiusLg
    color: Qt.rgba(Style.Theme.background.r, Style.Theme.background.g, Style.Theme.background.b, Style.Theme.surfaceOpacity)
    border.width: 1
    border.color: root.critical ? Style.Theme.error : Style.Theme.border
    clip: true

    // Click runs the default action; right click only closes.
    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton)
                Services.NotificationService.dismiss(root.notification);
            else
                Services.NotificationService.activate(root.notification);
        }
    }

    RowLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Style.Theme.spacingMd
        spacing: Style.Theme.spacingMd

        // Icon box: sender's glyph, image, app icon or a bell glyph.
        Rectangle {
            visible: root.glyph !== "none"
            Layout.preferredWidth: root.iconSize
            Layout.preferredHeight: root.iconSize
            Layout.alignment: Qt.AlignTop
            radius: Style.Theme.radiusMd
            color: Style.Theme.surface
            clip: true

            Image {
                id: mainImage

                anchors.fill: parent
                source: root.glyph !== "" ? "" : root.imageSource !== "" ? root.imageSource : root.appIconSource
                sourceSize.width: root.iconSize * 2
                sourceSize.height: root.iconSize * 2
                fillMode: root.imageSource !== "" ? Image.PreserveAspectCrop : Image.PreserveAspectFit
                anchors.margins: root.imageSource !== "" ? 0 : 4
                asynchronous: true
                visible: status === Image.Ready
            }

            Common.CustomText {
                anchors.centerIn: parent
                text: root.glyph !== "" ? root.glyph : "󰂚"
                color: root.critical ? Style.Theme.error : Style.Theme.info
                font.pixelSize: Style.Theme.iconMedium
                visible: mainImage.status !== Image.Ready
            }

            // Small app icon on top of a contact image.
            Image {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                width: Math.round(root.iconSize * 0.45)
                height: width
                source: root.glyph === "" && root.imageSource !== "" ? root.appIconSource : ""
                sourceSize.width: width * 2
                sourceSize.height: height * 2
                visible: root.imageSource !== "" && status === Image.Ready
            }

        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 2

            // App name and age.
            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                Common.CustomText {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: root.notification.appName || "Notification"
                    textFormat: Text.PlainText
                    variant: "caption"
                    wrapMode: Text.NoWrap
                    elide: Text.ElideRight
                }

                Common.CustomText {
                    text: root.age()
                    variant: "caption"
                    wrapMode: Text.NoWrap
                }

            }

            Common.CustomText {
                Layout.fillWidth: true
                text: root.notification.summary
                textFormat: Text.PlainText
                font.bold: true
                wrapMode: Text.NoWrap
                elide: Text.ElideRight
                visible: text !== ""
            }

            Common.CustomText {
                Layout.fillWidth: true
                text: root.notification.body
                textFormat: Text.PlainText
                variant: "secondary"
                wrapMode: Text.Wrap
                maximumLineCount: root.bodyLines
                elide: Text.ElideRight
                visible: text !== ""
            }

            // Action buttons, except the default action (the click).
            Flow {
                Layout.fillWidth: true
                Layout.topMargin: Style.Theme.spacingXs
                spacing: Style.Theme.spacingXs
                visible: actionRepeater.count > 0

                Repeater {
                    id: actionRepeater

                    model: Array.from(root.notification.actions).filter((action) => {
                        return action.identifier !== "default" && action.text !== "";
                    })

                    delegate: Rectangle {
                        required property var modelData

                        implicitWidth: actionText.implicitWidth + Style.Theme.spacingMd * 2
                        implicitHeight: actionText.implicitHeight + Style.Theme.spacingXs * 2
                        radius: Style.Theme.radiusSm
                        color: actionMouse.containsMouse ? Style.Theme.surfaceHover : Style.Theme.surface
                        border.width: 1
                        border.color: Style.Theme.border

                        Common.CustomText {
                            id: actionText

                            anchors.centerIn: parent
                            text: modelData.text
                            textFormat: Text.PlainText
                            variant: "caption"
                            color: Style.Theme.textPrimary
                            wrapMode: Text.NoWrap
                        }

                        MouseArea {
                            id: actionMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                modelData.invoke();
                                Services.NotificationService.dismiss(root.notification);
                            }
                        }

                    }

                }

            }

        }

    }

    // Countdown line under the content, inside the card's padding.
    Rectangle {
        id: countdown

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: Style.Theme.spacingMd
        anchors.rightMargin: Style.Theme.spacingMd
        anchors.bottomMargin: Style.Theme.spacingMd
        height: 3
        radius: height / 2
        color: Style.Theme.surface
        visible: root.showCountdown

        Rectangle {
            width: parent.width * root.remaining
            height: parent.height
            radius: parent.radius
            color: Style.Theme.info
        }

    }

    // Counts down, paused while the mouse is over the card.
    Timer {
        interval: 50
        repeat: true
        running: root.lifetime > 0 && !mouseArea.containsMouse
        onTriggered: {
            root.remaining = Math.max(0, root.remaining - interval / root.lifetime);
            if (root.remaining <= 0)
                Services.NotificationService.hidePopup(root.notification);

        }
    }

    // Keeps the age text current.
    Timer {
        interval: 30000
        repeat: true
        running: true
        onTriggered: root.now = new Date()
    }

}
