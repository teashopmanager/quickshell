/**
 * RepoForm.qml
 * ------------------------------------------------------------
 * The New repo / Publish to GitHub form, over the window it is in.
 *
 * HOW TO MODIFY:
 * - TEXTS: the CustomText items below.
 * - DEFAULTS: start() (private, normal repo; ~/.config folders get the
 *   history in its own folder).
 *
 * NOTE:
 * - mode "new": folder + name + private/public + kind; "publish": only
 *   name + private/public for the open repo.
 * - Keys: Tab next field, Alt+V private/public, Alt+S history folder,
 *   Enter create / publish, Esc cancel.
 */

import "../../appearance" as Style
import "../../ui" as Common
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: form

    property var ctl
    property string mode: "new"
    property bool isPrivate: true
    property bool separate: false
    property bool nameEdited: false

    function start(mode, folder, name) {
        form.mode = mode;
        form.isPrivate = true;
        form.separate = false;
        form.nameEdited = false;
        folderInput.text = folder;
        nameInput.text = name;
        (mode === "publish" ? nameInput : folderInput).forceActiveFocus();
    }

    function submit() {
        form.ctl.submitForm(form.mode, folderInput.text.trim(), nameInput.text.trim(), form.isPrivate, form.separate);
    }

    function formKeys(event) {
        const alt = event.modifiers & Qt.AltModifier;
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            form.submit();
        else if (event.key === Qt.Key_Escape)
            form.ctl.dialog = "";
        else if (alt && event.key === Qt.Key_V)
            form.isPrivate = !form.isPrivate;
        else if (alt && event.key === Qt.Key_S && form.mode === "new")
            form.separate = !form.separate;
        else
            return;
        event.accepted = true;
    }

    color: Qt.rgba(Style.Theme.background.r, Style.Theme.background.g, Style.Theme.background.b, 0.92)

    // Blocks clicks to the window below.
    MouseArea {
        anchors.fill: parent
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, 560)
        height: column.implicitHeight + Style.Theme.spacingLg * 2
        radius: Style.Theme.radiusMd
        color: Style.Theme.surface
        border.width: 1
        border.color: Style.Theme.border

        ColumnLayout {
            id: column

            anchors.fill: parent
            anchors.margins: Style.Theme.spacingLg
            spacing: Style.Theme.spacingSm

            Common.CustomText {
                text: form.mode === "publish" ? "Publish to GitHub" : "New repo"
                font.pixelSize: Style.Theme.fontLarge
                font.bold: true
            }

            Common.CustomText {
                Layout.fillWidth: true
                text: form.mode === "publish" ? "Creates the repo on GitHub and pushes this project." : "Makes the folder (if it doesn't exist yet) a git repo, creates it on GitHub and pushes everything in it."
                variant: "caption"
                color: Style.Theme.textSecondary
            }

            Common.CustomText {
                text: "Folder"
                variant: "caption"
                color: Style.Theme.textSecondary
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: folderInput.implicitHeight + Style.Theme.spacingSm * 2
                radius: Style.Theme.radiusSm
                color: Style.Theme.background
                border.width: 1
                border.color: folderInput.activeFocus ? Style.Theme.accent : Style.Theme.border
                opacity: form.mode === "publish" ? 0.6 : 1

                TextInput {
                    id: folderInput

                    anchors.fill: parent
                    anchors.margins: Style.Theme.spacingSm
                    color: Style.Theme.textPrimary
                    font.family: Style.Theme.fontFamily
                    font.pixelSize: Style.Theme.fontMedium
                    readOnly: form.mode === "publish"
                    clip: true
                    onTextChanged: {
                        if (form.mode !== "new")
                            return;

                        if (!form.nameEdited)
                            nameInput.text = text.replace(/\/+$/, "").split("/").pop();

                        // Config folders usually want their history elsewhere.
                        form.separate = text.startsWith("~/.config/") || text.includes("/.config/");
                    }
                    KeyNavigation.tab: nameInput
                    Keys.onPressed: event => {
                        return form.formKeys(event);
                    }
                }
            }

            Common.CustomText {
                text: "Name on GitHub"
                variant: "caption"
                color: Style.Theme.textSecondary
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: nameInput.implicitHeight + Style.Theme.spacingSm * 2
                radius: Style.Theme.radiusSm
                color: Style.Theme.background
                border.width: 1
                border.color: nameInput.activeFocus ? Style.Theme.accent : Style.Theme.border

                TextInput {
                    id: nameInput

                    anchors.fill: parent
                    anchors.margins: Style.Theme.spacingSm
                    color: Style.Theme.textPrimary
                    font.family: Style.Theme.fontFamily
                    font.pixelSize: Style.Theme.fontMedium
                    clip: true
                    onTextEdited: form.nameEdited = true
                    KeyNavigation.tab: form.mode === "publish" ? nameInput : folderInput
                    Keys.onPressed: event => {
                        return form.formKeys(event);
                    }
                }
            }

            // Toggles: Alt+V visibility, Alt+S separate history.
            Repeater {
                model: [["v", form.isPrivate ? "\u{F033E}  Private (only you)" : "\u{F06D0}  Public (anyone can see it)", "Alt+V", true], ["s", form.separate ? "\u{F0493}  History in its own folder (~/." + (nameInput.text || "name") + "-git), like qsgit" : "\u{F024B}  Normal repo (.git inside the folder)", "Alt+S", form.mode === "new"]]

                delegate: Rectangle {
                    id: toggle

                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: toggleText.implicitHeight + Style.Theme.spacingSm * 2
                    radius: Style.Theme.radiusSm
                    color: toggleMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"
                    border.width: 1
                    border.color: Style.Theme.border
                    visible: toggle.modelData[3]

                    Common.CustomText {
                        id: toggleText

                        anchors.left: parent.left
                        anchors.right: toggleHint.left
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: Style.Theme.spacingMd
                        text: toggle.modelData[1]
                        variant: "caption"
                        wrapMode: Text.NoWrap
                        elide: Text.ElideRight
                    }

                    Common.CustomText {
                        id: toggleHint

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.rightMargin: Style.Theme.spacingMd
                        text: "click or " + toggle.modelData[2]
                        variant: "caption"
                        color: Style.Theme.textSecondary
                    }

                    MouseArea {
                        id: toggleMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (toggle.modelData[0] === "v")
                                form.isPrivate = !form.isPrivate;
                            else
                                form.separate = !form.separate;
                        }
                    }
                }
            }

            Common.KeyHints {
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                leftText: "Tab Next field  ·  Alt+V Private/public" + (form.mode === "new" ? "  ·  Alt+S History folder" : "")
                rightText: "Enter " + (form.mode === "publish" ? "Publish" : "Create") + "  ·  Esc Cancel"
            }
        }
    }
}
