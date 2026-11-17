/**
 * PokemonAnswer.qml
 * ------------------------------------------------------------
 * Answer input and feedback for the Who's That Pokémon game.
 *
 * HOW TO MODIFY:
 * - Change the shortcut keys in the CustomTextField onKeyPressed handler.
 * - Change texts and variants in the CustomText elements below.
 * - Change field appearance in ui/CustomTextField.qml.
 *
 * NOTE:
 * - Enter submits the guess, or starts the next round when revealed.
 * - 1 reveals the Pokémon, 2 skips the round.
 * - Pokemon.qml connects the signals to PokemonService.
 */

import "../../../ui" as Components
import "../../../appearance" as Style
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property bool loading: false
    property bool revealed: false
    property bool correct: false
    property string pokemonName: ""
    property bool incorrect: false
    property int attempts: 0
    property int maxAttempts: 3
    readonly property int remainingAttempts: Math.max(0, maxAttempts - attempts)

    signal guessSubmitted(string answer)
    signal nextRequested()
    signal revealRequested()
    signal skipRequested()

    function submitAnswer() {
        if (root.loading)
            return ;

        if (root.revealed) {
            root.nextRequested();
            return ;
        }
        const answer = answerField.text.trim();
        if (answer === "")
            return ;

        root.incorrect = false;
        root.guessSubmitted(answer);
    }

    function reset() {
        answerField.clear();
        root.incorrect = false;
        answerField.focusInput();
    }

    function focusInput() {
        answerField.focusInput();
    }

    implicitWidth: 320
    implicitHeight: content.implicitHeight
    Component.onCompleted: Qt.callLater(focusInput)

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Style.Theme.spacingMd

        // Answer input using the shared text field.
        Components.CustomTextField {
            id: answerField

            Layout.fillWidth: true
            placeholder: "Enter Pokémon name..."
            enabled: !root.loading
            onTextEdited: root.incorrect = false
            onAccepted: root.submitAnswer()
            onKeyPressed: function(event) {
                if (event.key === Qt.Key_1 && event.modifiers === Qt.NoModifier) {
                    root.revealRequested();
                    event.accepted = true;
                } else if (event.key === Qt.Key_2 && event.modifiers === Qt.NoModifier) {
                    root.skipRequested();
                    event.accepted = true;
                }
            }
        }

        Components.CustomButton {
            Layout.fillWidth: true
            Layout.preferredHeight: 44
            text: root.revealed ? "Next Pokémon" : "Guess"
            enabled: !root.loading && (root.revealed || answerField.text.trim() !== "")
            onClicked: root.submitAnswer()
        }

        Components.CustomText {
            Layout.alignment: Qt.AlignHCenter
            visible: !root.revealed
            text: root.remainingAttempts + " attempts remaining"
            variant: "caption"
        }

        Components.CustomText {
            Layout.alignment: Qt.AlignHCenter
            visible: root.incorrect && !root.revealed
            text: "Incorrect! Try again."
            variant: "caption"
            color: Style.Theme.accent
        }

        Components.CustomText {
            Layout.alignment: Qt.AlignHCenter
            visible: root.revealed
            text: root.pokemonName !== "" ? "It's " + root.pokemonName + "!" : ""
            variant: "title"
            color: Style.Theme.accent
        }

        Components.CustomText {
            Layout.alignment: Qt.AlignHCenter
            visible: root.revealed && !root.correct
            text: "Better luck next time!"
            variant: "caption"
        }

    }

}
