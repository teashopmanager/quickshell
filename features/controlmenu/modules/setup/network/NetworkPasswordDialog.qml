/**
 * NetworkPasswordDialog.qml
 * ------------------------------------------------------------
 * Requests a password when connecting to a secured Wi-Fi network. Displays the
 * selected SSID and supports password visibility.
 *
 * HOW TO MODIFY:
 * - Change dialogWidth to adjust the dialog size.
 * - Modify the text and spacing to customize the layout.
 * - Adjust the appearance using the shared Dashboard Style.Theme.
 * - Configure dialog shadows in Appearance > Effects.
 * - Configure transitions in Appearance > Effects.
 * - Modify ui/TransitionContainer.qml to add styles.
 * - To extend it:
 *     1. Add additional input validation if needed.
 *     2. Add connection-specific options to the dialog.
 *     3. Forward additional information through signals.
 *
 * NOTE:
 * - This component does not execute backend commands.
 * - The parent handles connection requests.
 * - The password is cleared when the dialog closes.
 * - The dialog shadow follows the global appearance settings.
 * - The dialog remains visible during its closing transition.
 */

import "../../../../../ui" as Common
import "../../../../../appearance" as Style
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    // Controls whether the password dialog is displayed.
    property bool opened: false
    // Stores the SSID of the selected Wi-Fi network.
    property string ssid: ""
    // Controls the maximum width of the dialog.
    property int dialogWidth: 360
    // Controls whether the password is visible.
    property bool showPassword: false

    // Requests a connection using the entered password.
    signal submitted(string password)
    // Notifies the parent when password entry is cancelled.
    signal cancelled()

    // Forwards the password and clears the input field.
    function submit() {
        if (!opened || passwordInput.text.length === 0)
            return ;

        const password = passwordInput.text;
        submitted(password);
        passwordInput.text = "";
    }

    // Clears the password whenever the dialog closes.
    onOpenedChanged: {
        if (!opened) {
            passwordInput.text = "";
            showPassword = false;
            // Starts the selected shared closing transition.
            dialogContainer.close();
        } else {
            // Starts the selected shared opening transition.
            dialogContainer.open();
            passwordInput.forceActiveFocus();
        }
    }
    // Covers the parent while the dialog is open or animating.
    anchors.fill: parent
    visible: dialogContainer.windowActive
    z: 100

    // Darkens the background behind the dialog.
    Rectangle {
        anchors.fill: parent
        color: "#99000000"
        // Fades the overlay together with the dialog.
        opacity: dialogContainer.transitionProgress

        MouseArea {
            anchors.fill: parent
            enabled: root.opened
            onClicked: root.cancelled()
        }

    }

    // Animates the dialog and its surrounding shadow.
    Common.TransitionContainer {
        id: dialogContainer

        width: dialogCard.width
        height: dialogCard.height
        anchors.centerIn: parent

        // Draws a soft shadow behind the password dialog.
        RectangularGlow {
            id: dialogShadow

            anchors.fill: dialogCard
            anchors.verticalCenterOffset: 3
            visible: Style.Theme.shadowsEnabled
            glowRadius: 4 + Style.Theme.shadowStrength
            spread: 0.15
            color: Qt.rgba(0, 0, 0, Style.Theme.shadowStrength / 25)
            cornerRadius: Style.Theme.radius

            Behavior on color {
                enabled: Style.Theme.animationsEnabled

                ColorAnimation {
                    duration: Style.Theme.animationDuration
                    easing.type: Easing.InOutCubic
                }

            }

            Behavior on glowRadius {
                enabled: Style.Theme.animationsEnabled

                NumberAnimation {
                    duration: Style.Theme.animationDuration
                    easing.type: Easing.InOutCubic
                }

            }

        }

        // Centers the password dialog inside the available area.
        Common.Card {
            id: dialogCard

            width: Math.max(0, Math.min(root.dialogWidth, root.width - 32))
            height: contentLayout.implicitHeight + 36
            anchors.centerIn: parent
            outlined: true
            clickable: false

            // Arranges the dialog heading, input and actions.
            ColumnLayout {
                id: contentLayout

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 18
                spacing: 16

                // Displays the dialog title and selected network.
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Common.CustomText {
                        Layout.fillWidth: true
                        text: "Connect to Wi-Fi"
                        font.pixelSize: 16
                        font.bold: true
                    }

                    Common.CustomText {
                        Layout.fillWidth: true
                        text: root.ssid
                        variant: "secondary"
                        elide: Text.ElideRight
                    }

                }

                // Displays the password field and visibility control.
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Common.CustomText {
                        text: "Password"
                        variant: "secondary"
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 42
                        radius: Style.Theme.radius
                        color: Style.Theme.surface
                        border.width: 1
                        border.color: passwordInput.activeFocus ? Style.Theme.accent : Style.Theme.border

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 8
                            spacing: 8

                            // Accepts the Wi-Fi password.
                            TextInput {
                                id: passwordInput

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                verticalAlignment: TextInput.AlignVCenter
                                font.family: Style.Theme.fontFamily
                                font.pixelSize: 13
                                color: Style.Theme.textPrimary
                                echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                                selectByMouse: true
                                clip: true
                                // Submits the password when Enter is pressed.
                                Keys.onReturnPressed: root.submit()
                                Keys.onEnterPressed: root.submit()
                                Keys.onEscapePressed: root.cancelled()
                                // Shows or hides the password with Tab.
                                Keys.onTabPressed: (event) => {
                                    root.showPassword = !root.showPassword;
                                    event.accepted = true;
                                }
                            }

                            // Toggles password visibility.
                            Common.CustomButton {
                                Layout.preferredWidth: 62
                                Layout.preferredHeight: 28
                                text: root.showPassword ? "Hide" : "Show"
                                outlined: true
                                onClicked: {
                                    root.showPassword = !root.showPassword;
                                }
                            }

                        }

                    }

                }

                // Displays the dialog action buttons.
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Item {
                        Layout.fillWidth: true
                    }

                    Common.CustomButton {
                        Layout.preferredWidth: 100
                        Layout.preferredHeight: 36
                        text: "Cancel"
                        outlined: true
                        onClicked: root.cancelled()
                    }

                    Common.CustomButton {
                        Layout.preferredWidth: 110
                        Layout.preferredHeight: 36
                        text: "Connect"
                        outlined: false
                        enabled: passwordInput.text.length > 0
                        onClicked: root.submit()
                    }

                }

            }

        }

    }

}
