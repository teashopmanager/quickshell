/**
 * Pokemon.qml
 * ------------------------------------------------------------
 *     Provides the main interface for Who's That Pokémon.
 *     Connects the Pokémon image, answer input and score display.
 *     Uses the shared Quickshell theme and reusable components.
 *
 * Features:
 *     - Displays a random Pokémon silhouette.
 *     - Allows the player to guess the Pokémon's name.
 *     - Reveals the Pokémon after a correct guess.
 *     - Supports skipping and starting new rounds.
 *     - Displays score, rounds and accuracy.
 *     - Automatically follows the active theme.
 *
 * HOW TO MODIFY:
 * - Change layout dimensions in the properties section.
 * - Change colors and typography through Theme.qml.
 * - Change button appearances through CustomButton.qml.
 * - Change image behavior through PokemonImage.qml.
 * - Change the answer field through ui/CustomTextField.qml.
 * - Change game rules through PokemonService.qml.
 * - Dependencies:
 * - PokemonService.qml
 * - components/PokemonImage.qml
 * - components/PokemonAnswer.qml
 * - components/PokemonScore.qml
 * - ui/CustomButton.qml
 * - ui/Card.qml
 * - ui/CustomText.qml
 * - ui/CustomTextField.qml (through PokemonAnswer.qml)
 * - appearance/Theme.qml
 *
 * NOTE:
 * - This component provides the game content.
 * - The popup window and IPC controls are defined separately.
 */

import "." as PokemonModule
import "../../appearance" as Style
import "../../ui" as Components
import "./components" as PokemonComponents
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    readonly property int contentWidth: 380
    readonly property int imageSize: 240
    // false releases the picture while the window is closed (set by PokemonPopup).
    property bool shown: true

    function startGame() {
        if (PokemonModule.PokemonService.pokemonId === 0)
            PokemonModule.PokemonService.nextPokemon();

    }

    function nextRound() {
        pokemonAnswer.reset();
        PokemonModule.PokemonService.nextPokemon();
    }

    function resetGame() {
        pokemonAnswer.reset();
        PokemonModule.PokemonService.resetGame();
    }

    // Gives the answer field keyboard focus. Called when the popup opens.
    function focusAnswer() {
        pokemonAnswer.focusInput();
    }

    implicitWidth: contentWidth
    implicitHeight: content.implicitHeight
    Component.onCompleted: startGame()

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Style.Theme.spacingLg

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Style.Theme.spacingXs

            Components.CustomText {
                Layout.alignment: Qt.AlignHCenter
                text: "Who's That Pokémon?"
                variant: "title"
            }

        }

        Components.Card {
            Layout.fillWidth: true
            Layout.preferredHeight: root.imageSize + Style.Theme.spacingLg * 2
            outlined: true

            PokemonComponents.PokemonImage {
                anchors.centerIn: parent
                width: root.imageSize
                height: root.imageSize
                source: root.shown ? PokemonService.pokemonImage : ""
                revealed: PokemonModule.PokemonService.revealed
                loading: PokemonService.loading
            }

        }

        Components.CustomText {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignHCenter
            visible: PokemonService.errorMessage !== ""
            text: PokemonService.errorMessage
            variant: "secondary"
            color: Style.Theme.accent
            horizontalAlignment: Text.AlignHCenter
        }

        PokemonComponents.PokemonAnswer {
            id: pokemonAnswer

            Layout.fillWidth: true
            loading: PokemonModule.PokemonService.loading || PokemonModule.PokemonService.errorMessage !== ""
            revealed: PokemonModule.PokemonService.revealed
            correct: PokemonModule.PokemonService.correct
            pokemonName: PokemonModule.PokemonService.pokemonName
            attempts: PokemonModule.PokemonService.attempts
            maxAttempts: PokemonModule.PokemonService.maxAttempts
            onGuessSubmitted: function(answer) {
                const isCorrect = PokemonModule.PokemonService.checkAnswer(answer);
                if (!isCorrect)
                    pokemonAnswer.incorrect = true;

            }
            onNextRequested: root.nextRound()
            onRevealRequested: {
                PokemonModule.PokemonService.revealPokemon();
            }
            onSkipRequested: {
                if (!PokemonModule.PokemonService.loading)
                    root.nextRound();

            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Style.Theme.spacingMd

            Components.CustomButton {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                text: "1 Reveal"
                outlined: true
                enabled: !PokemonService.loading && !PokemonService.revealed && PokemonService.pokemonName !== "" && PokemonService.errorMessage === ""
                onClicked: PokemonService.revealPokemon()
            }

            Components.CustomButton {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                outlined: true
                text: PokemonService.revealed ? "2 Next Pokémon" : "2 Skip"
                enabled: !PokemonService.loading
                onClicked: root.nextRound()
            }

        }

        PokemonComponents.PokemonScore {
            Layout.fillWidth: true
            score: PokemonModule.PokemonService.score
            rounds: PokemonService.rounds
        }

        Components.CustomButton {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 160
            Layout.preferredHeight: 40
            text: "Reset Game"
            outlined: true
            onClicked: root.resetGame()
        }

    }

}
