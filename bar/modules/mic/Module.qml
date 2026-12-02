import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../../../appearance"
import "../.."
import "../../components"
/**
 * mic/Module.qml
 * ------------------------------------------------------------
 * mic: the default microphone.
 *   click   mute / unmute
 *   scroll  microphone volume (5% per step)
 * Red icon when muted. Hidden when there is no microphone.
 *
 * Category: Sound and media (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "cyan"
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool muted: root.source?.audio?.muted ?? true
    readonly property real volume: root.source?.audio?.volume ?? 0

    visible: root.source !== null
    icon: root.muted ? "\u{F036D}" : "\u{F036C}"
    textIcon: "mic"
    label: root.muted ? "" : Math.round(root.volume * 100) + "%"
    // 0-1 for the displays (bar, ring, ...); muted = empty.
    value: root.muted ? 0 : Math.min(1, root.volume)
    iconColor: root.muted ? Theme.named("red") : tintColor
    clickable: true
    onClicked: {
        if (root.source?.audio)
            root.source.audio.muted = !root.muted;
    }
    onScrolled: (delta) => {
        if (root.source?.audio)
            root.source.audio.volume = Math.max(0, Math.min(1, root.volume + (delta > 0 ? 0.05 : -0.05)));
    }

    // Needed to read and change the microphone's volume and mute.
    PwObjectTracker {
        objects: root.source ? [root.source] : []
    }

    // Slider on hover.
    expand: Component {
        BarSlider {
            value: root.volume
            color: root.paint
            onMoved: (value) => {
                if (root.source?.audio) {
                    root.source.audio.muted = false;
                    root.source.audio.volume = value;
                }
            }
        }

    }

}
