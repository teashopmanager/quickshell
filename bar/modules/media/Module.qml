import QtQuick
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
 * Shows the playing player first. Hidden when nothing is open.
 * "artist – title" scrolls like a band when it is wider than
 * "mediaWidth" in "bar" in state/appearance.json (default 180 px);
 * "mediaScrollSpeed" sets the speed in px per second (default 30).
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

    visible: root.player !== null
    icon: root.player && root.player.isPlaying ? "\u{F075A}" : "\u{F03E4}"
    textIcon: "mus"
    label: root.text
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
}
