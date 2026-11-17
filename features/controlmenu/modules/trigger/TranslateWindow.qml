/**
 * TranslateWindow.qml
 * ------------------------------------------------------------
 * Translates the clipboard (or what you type), for Control Menu › Trigger ›
 * Translate.
 *
 * RESPONSIBILITY:
 * - Shows the copied text and its translation.
 * - Type in the field to translate something else instead.
 * - Tab switches the target language (Swedish, English, ...).
 *   Swedish text is translated to English by default, all other
 *   text to Swedish.
 * - Enter copies the translation and closes the window.
 *
 * HOW TO MODIFY:
 * - Change the languages in languages: [code, name].
 *
 * NOTE:
 * - Opened by Trigger.qml through open().
 * - Needs translate-shell (sudo pacman -S translate-shell) and a network.
 * - Left with an empty field goes back to the Control Menu.
 */

import "../../../../ui" as Common
import "../../../../appearance" as Style
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    readonly property string script: Qt.resolvedUrl("translate.sh").toString().replace("file://", "")
    // Target languages, in Tab order: [code, name].
    readonly property var languages: [["sv", "Swedish"], ["en", "English"], ["de", "German"], ["es", "Spanish"], ["fr", "French"]]
    property int target: 0
    // The clipboard when the window opened.
    property string clipboard: ""
    // What is typed in the field (empty = use the clipboard).
    property string typed: ""
    readonly property string source: root.typed.trim() !== "" ? root.typed : root.clipboard
    property string translation: ""
    property string error: ""

    signal backRequested()

    function open() {
        root.typed = "";
        root.clipboard = "";
        root.translation = "";
        root.error = "";
        searchField.clear();
        clipboardProcess.running = true;
        popup.open();
        searchField.focusInput();
    }

    function close() {
        popup.close();
    }

    // Swedish-looking text -> English, everything else -> Swedish.
    function guessTarget(text) {
        const swedish = /[åäöÅÄÖ]|\b(och|att|det|som|är|inte|jag|du|vi|för|med|på|av|till|har|kan|den)\b/i.test(text);
        return swedish ? 1 : 0;
    }

    function translate() {
        if (root.source.trim() === "") {
            root.translation = "";
            return ;
        }
        if (translateProcess.running)
            translateProcess.running = false;

        root.error = "";
        translateProcess.command = [root.script, root.languages[root.target][0], root.source];
        translateProcess.running = true;
    }

    // Copies the translation and closes.
    function copy() {
        if (root.translation === "")
            return ;

        root.close();
        Quickshell.execDetached(["sh", "-c", "printf %s \"$1\" | wl-copy && notify-send -a Translate 'Translation copied' \"$1\"", "sh", root.translation]);
    }

    onTargetChanged: root.translate()

    Process {
        id: clipboardProcess

        command: ["wl-paste", "--no-newline", "--type", "text"]

        stdout: StdioCollector {
            onStreamFinished: {
                root.clipboard = text.slice(0, 2000);
                root.target = root.guessTarget(root.clipboard);
                root.translate();
            }
        }
    }

    Process {
        id: translateProcess

        stdout: StdioCollector {
            onStreamFinished: root.translation = text.trim()
        }

        stderr: StdioCollector {
            onStreamFinished: root.error = text.trim()
        }
    }

    // Waits until you stop typing before asking again.
    Timer {
        id: typingDelay

        interval: 600
        onTriggered: root.translate()
    }

    Common.CenteredPopup {
        id: popup

        contentWidth: Math.round(Style.WindowSizes.keybindsWidth * 0.75)
        contentHeight: column.implicitHeight

        ColumnLayout {
            id: column

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Style.Theme.spacingMd

            Common.CustomText {
                Layout.fillWidth: true
                text: "\u{F05CA}  Translate"
                font.pixelSize: Style.Theme.fontLarge
                font.weight: Font.Bold
            }

            // Target languages; Tab moves between them.
            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                Repeater {
                    model: root.languages

                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        readonly property bool chosen: index === root.target

                        Layout.fillWidth: true
                        implicitHeight: languageText.implicitHeight + Style.Theme.spacingSm * 2
                        radius: Style.Theme.radiusMd
                        color: chosen ? Qt.rgba(Style.Theme.accent.r, Style.Theme.accent.g, Style.Theme.accent.b, 0.18) : Style.Theme.surface
                        border.width: 1
                        border.color: chosen ? Style.Theme.accent : Style.Theme.border

                        Common.CustomText {
                            id: languageText

                            anchors.centerIn: parent
                            text: modelData[1]
                            font.bold: chosen
                            color: chosen ? Style.Theme.accent : Style.Theme.textPrimary
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.target = index
                        }

                    }

                }

            }

            Common.SearchField {
                id: searchField

                Layout.fillWidth: true
                placeholder: "Type to translate something else..."
                onTextEdited: {
                    root.typed = searchField.text;
                    typingDelay.restart();
                }
                onAccepted: root.copy()
                onCancelled: root.close()
                onKeyPressed: function(event) {
                    if (event.key === Qt.Key_Tab) {
                        root.target = (root.target + 1) % root.languages.length;
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Backtab) {
                        root.target = (root.target + root.languages.length - 1) % root.languages.length;
                        event.accepted = true;
                    } else if (searchField.text === "" && event.key === Qt.Key_Left) {
                        root.close();
                        root.backRequested();
                        event.accepted = true;
                    }
                }
            }

            // The text being translated.
            Common.CustomText {
                Layout.fillWidth: true
                text: root.source !== "" ? root.source : "Copy some text first, or type above."
                variant: "secondary"
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Style.Theme.border
            }

            // The translation.
            Common.CustomText {
                Layout.fillWidth: true
                Layout.minimumHeight: Style.Theme.fontLarge * 2
                text: root.error !== "" ? root.error : translateProcess.running ? "Translating..." : root.translation
                font.pixelSize: Style.Theme.fontLarge
                color: root.error !== "" ? Style.Theme.named("red") : Style.Theme.textPrimary
                wrapMode: Text.Wrap
                maximumLineCount: 8
                elide: Text.ElideRight
            }

            Common.KeyHints {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(implicitHeight, Style.Theme.fontMedium + Style.Theme.spacingMd)
                leftText: "Tab Language  ·  ← Back"
                rightText: "Enter Copy  ·  Esc Close"
            }

        }

    }

}
