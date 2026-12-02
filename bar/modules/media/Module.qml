import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import "../../../appearance"
import "../.."
import "../../components"
/**
 * media/Module.qml
 * ------------------------------------------------------------
 * media: the song playing in Spotify, a browser, mpv, ... (MPRIS).
 *   left click   play / pause
 *   right click  next song
 *   middle click previous song
 *   scroll       next / previous song
 *   hover        previous / next buttons slide out, and a card with the
 *                cover, the album and how far into the song it is
 * Variants (edit mode): Text, Cover (the cover instead of the icon, just
 * the title), Progress (a line under it), Equalizer (moving bars while
 * playing), Icon only.
 * Shows the playing player first. Hidden when nothing is open.
 * "artist – title" scrolls like a band when it is wider than
 * "mediaWidth" in state/bar.json (default 180 px);
 * "mediaScrollSpeed" sets the speed in px per second (default 30).
 *
 * Category: Sound and media (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "green"
    readonly property var players: Array.from(Mpris.players.values)
    readonly property var player: root.players.find((p) => {
        return p.isPlaying;
    }) ?? root.players[0] ?? null
    readonly property string text: root.player ? [root.player.trackArtist, root.player.trackTitle].filter((part) => {
        return part;
    }).join(" – ") : ""

    variants: ["text", "cover", "progress", "equalizer", "icon"]
    variantLabels: ({
        "icon": "Icon only"
    })
    visible: root.player !== null
    icon: root.player && root.player.isPlaying ? "\u{F075A}" : "\u{F03E4}"
    iconSource: root.variant === "cover" ? (root.player?.trackArtUrl ?? "") : ""
    customSource: root.variant === "equalizer" ? Qt.resolvedUrl("variants/Equalizer.qml") : ""
    textIcon: "mus"
    label: root.variant === "icon" ? "" : root.variant === "cover" ? (root.player?.trackTitle || root.text) : root.text
    maxLabelWidth: Appearance.data?.bar?.mediaWidth ?? 180
    scrollSpeed: Appearance.data?.bar?.mediaScrollSpeed ?? 30
    // ms standing still at the start of each round (0 = never stops).
    scrollPause: Appearance.data?.bar?.mediaScrollPause ?? 2000
    // false = keeps scrolling while the mouse is over it.
    scrollPauseOnHover: Appearance.data?.bar?.mediaPauseOnHover ?? true
    clickable: true
    onClicked: (mouse) => {
        if (!root.player)
            return ;

        if (mouse.button === Qt.RightButton && root.player.canGoNext)
            root.player.next();
        else if (mouse.button === Qt.MiddleButton && root.player.canGoPrevious)
            root.player.previous();
        else if (mouse.button === Qt.LeftButton && root.player.canTogglePlaying)
            root.player.togglePlaying();
    }
    onScrolled: (delta) => {
        if (!root.player)
            return ;

        if (delta < 0 && root.player.canGoNext)
            root.player.next();
        else if (delta > 0 && root.player.canGoPrevious)
            root.player.previous();
    }

    // 225 -> "3:45".
    function time(seconds) {
        const s = Math.max(0, Math.floor(seconds || 0));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }

    // Previous and next on hover.
    expand: Component {
        Row {
            spacing: 0

            BarIconButton {
                icon: "\u{F04AE}"
                glyphColor: root.paint
                active: root.player?.canGoPrevious ?? false
                onClicked: root.player.previous()
            }

            BarIconButton {
                icon: "\u{F04AD}"
                glyphColor: root.paint
                active: root.player?.canGoNext ?? false
                onClicked: root.player.next()
            }

        }

    }

    // Cover, song, album and progress.
    popout: Component {
        RowLayout {
            spacing: 12

            Image {
                visible: status === Image.Ready
                Layout.preferredWidth: 72
                Layout.preferredHeight: 72
                source: root.player?.trackArtUrl ?? ""
                sourceSize.width: 144
                sourceSize.height: 144
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }

            ColumnLayout {
                spacing: 3

                Text {
                    Layout.maximumWidth: 240
                    text: root.player?.trackTitle || "Unknown"
                    elide: Text.ElideRight
                    color: BarColors.foreground
                    font.family: BarStyle.font
                    font.pixelSize: BarStyle.fontSize + 1
                    font.bold: true
                }

                Text {
                    Layout.maximumWidth: 240
                    visible: text !== ""
                    text: root.player?.trackArtist ?? ""
                    elide: Text.ElideRight
                    color: BarColors.foreground
                    font.family: BarStyle.font
                    font.pixelSize: BarStyle.fontSize
                }

                Text {
                    Layout.maximumWidth: 240
                    visible: text !== ""
                    text: [root.player?.trackAlbum, root.player?.identity].filter((part) => {
                        return part;
                    }).join(" · ")
                    elide: Text.ElideRight
                    color: BarColors.muted
                    font.family: BarStyle.font
                    font.pixelSize: BarStyle.fontSize - 1
                }

                // Progress: a line and "1:23 / 3:45".
                Item {
                    visible: root.player?.lengthSupported ?? false
                    Layout.preferredWidth: 240
                    Layout.preferredHeight: 18

                    Rectangle {
                        y: 2
                        width: parent.width
                        height: 3
                        radius: 1.5
                        color: BarColors.border

                        Rectangle {
                            width: parent.width * Math.min(1, (root.player?.position ?? 0) / Math.max(1, root.player?.length ?? 1))
                            height: parent.height
                            radius: parent.radius
                            color: root.paint
                        }

                    }

                    Text {
                        anchors.bottom: parent.bottom
                        anchors.right: parent.right
                        text: root.time(root.player?.position) + " / " + root.time(root.player?.length)
                        color: BarColors.muted
                        font.family: BarStyle.font
                        font.pixelSize: BarStyle.fontSize - 2
                    }

                }

            }

            // MPRIS doesn't send the position while playing; ask once a
            // second, only while the card is open.
            Timer {
                interval: 1000
                repeat: true
                running: root.player?.isPlaying ?? false
                triggeredOnStart: true
                onTriggered: root.player.positionChanged()
            }

        }

    }

    // VARIANTS: progress, a line under the module that fills with the song.
    Rectangle {
        visible: root.variant === "progress" && (root.player?.lengthSupported ?? false)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - BarStyle.modulePadding * 2
        height: 2
        radius: 1
        color: BarColors.border

        Rectangle {
            width: parent.width * Math.min(1, (root.player?.position ?? 0) / Math.max(1, root.player?.length ?? 1))
            height: parent.height
            radius: parent.radius
            color: root.onColor ? BarColors.onAccent : root.paint
        }

    }

    // MPRIS doesn't send the position while playing: ask once a second,
    // only for the progress line.
    Timer {
        interval: 1000
        repeat: true
        running: root.variant === "progress" && root.visible && (root.player?.isPlaying ?? false)
        onTriggered: root.player.positionChanged()
    }

}
