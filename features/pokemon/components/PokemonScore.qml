/**
 * PokemonScore.qml
 * ------------------------------------------------------------
 *     Displays the player's Pokémon guessing statistics.
 *     Uses shared Quickshell components and theme settings.
 *
 * Features:
 *     - Displays correct guesses.
 *     - Displays completed rounds.
 *     - Calculates answer accuracy.
 *     - Automatically follows the active theme.
 *
 * HOW TO MODIFY:
 * - Change card dimensions in the layout section.
 * - Change spacing through Theme.qml.
 * - Change typography through CustomText.qml.
 */

import "../../../ui" as Components
import "../../../appearance" as Style
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property int score: 0
    property int rounds: 0
    readonly property int accuracy: rounds > 0 ? Math.round((score / rounds) * 100) : 0

    implicitWidth: 360
    implicitHeight: content.implicitHeight

    RowLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Style.Theme.spacingMd

        Components.Card {
            Layout.fillWidth: true
            Layout.preferredHeight: 80
            outlined: true

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Style.Theme.spacingXs

                Components.CustomText {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.score.toString()
                    variant: "title"
                    color: Style.Theme.accent
                }

                Components.CustomText {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Score"
                    variant: "caption"
                }

            }

        }

        Components.Card {
            Layout.fillWidth: true
            Layout.preferredHeight: 80
            outlined: true

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Style.Theme.spacingXs

                Components.CustomText {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.rounds.toString()
                    variant: "title"
                }

                Components.CustomText {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Rounds"
                    variant: "caption"
                }

            }

        }

        Components.Card {
            Layout.fillWidth: true
            Layout.preferredHeight: 80
            outlined: true

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Style.Theme.spacingXs

                Components.CustomText {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.accuracy + "%"
                    variant: "title"
                }

                Components.CustomText {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Accuracy"
                    variant: "caption"
                }

            }

        }

    }

}
