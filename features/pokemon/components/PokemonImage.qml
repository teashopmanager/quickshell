/**
 * PokemonImage.qml
 * ------------------------------------------------------------
 * Displays a Pokémon as a silhouette or its original artwork.
 *
 * HOW TO MODIFY:
 * - Change the default image size using implicitWidth
 *   and implicitHeight.
 * - Change the silhouette color using colorizationColor.
 * - Change animation settings through Theme.qml.
 * - Change loading messages below.
 */

import "../../../ui" as Components
import "../../../appearance" as Style
import QtQuick
import QtQuick.Effects

Item {
    id: root

    property string source: ""
    property bool revealed: false
    property bool loading: false
    readonly property bool imageReady: pokemonImage.status === Image.Ready

    implicitWidth: 240
    implicitHeight: 240

    Image {
        id: pokemonImage

        anchors.fill: parent
        source: root.source
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        cache: true
        smooth: true
        mipmap: true
        visible: false
    }

    MultiEffect {
        id: silhouetteEffect

        anchors.fill: pokemonImage
        source: pokemonImage
        visible: root.imageReady && !root.loading
        colorizationColor: "#000000"
        colorization: root.revealed ? 0 : 1

        Behavior on colorization {
            enabled: Style.Theme.animationsEnabled

            NumberAnimation {
                duration: Style.Theme.animationDuration
                easing.type: Easing.InOutCubic
            }

        }

    }

    Components.CustomText {
        anchors.centerIn: parent
        text: "Loading Pokémon..."
        variant: "secondary"
        visible: root.loading || (root.source !== "" && pokemonImage.status === Image.Loading)
    }

    Components.CustomText {
        anchors.centerIn: parent
        text: "Image unavailable"
        variant: "caption"
        color: Style.Theme.textSecondary
        visible: !root.loading && pokemonImage.status === Image.Error
    }

}
