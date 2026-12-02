import QtQuick
import Quickshell.Services.Pipewire
import "../.."
import "../../components"
/**
 * volume/Module.qml
 * ------------------------------------------------------------
 * Volume through PipeWire. Scroll: ±5%. Click: mute.
 *   left click    mute / unmute
 *   middle click  mute / unmute the microphone
 *   right click   Control Menu › Setup › Audio
 *   scroll        volume ±5%
 *   hover         a slider slides out (drag or click to set)
 *
 * HOW TO MODIFY:
 * - Change where right click leads: edit menuRoute (labels in lowercase,
 *   spaces as "-", levels joined by dots).
 *
 * Category: Sound and media (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root
    // Own color in colored looks (edit mode can change it).
    tint: "cyan"
    // Short word instead of the icon in text styles (Terminal).
    textIcon: "vol"

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property int volume: Math.round((sink?.audio?.volume ?? 0) * 100)
    // Control Menu route opened on right click.
    menuRoute: "setup.audio"
    menuButton: Qt.RightButton

    icon: muted ? "󰖁" : volume < 34 ? "󰕿" : volume < 67 ? "󰖀" : "󰕾"
    iconColor: muted ? BarColors.error : tintColor
    label: muted ? "" : volume + "%"
    // 0-1 for the displays (bar, ring, ...); muted = empty.
    value: muted ? 0 : volume / 100
    labelColor: muted ? BarColors.error : BarColors.foreground
    clickable: true

    // Left click: mute (right click opens menuRoute).
    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton && sink?.audio)
            sink.audio.muted = !sink.audio.muted;
        else if (mouse.button === Qt.MiddleButton && source?.audio)
            source.audio.muted = !source.audio.muted;

    }

    onScrolled: delta => {
        if (!sink?.audio)
            return;
        const step = delta > 0 ? 0.05 : -0.05;
        sink.audio.volume = Math.max(0, Math.min(1, sink.audio.volume + step));
    }

    // Needed so volume and mute can be read.
    // The microphone, for middle click.
    readonly property PwNode source: Pipewire.defaultAudioSource

    // Slider on hover.
    expand: Component {
        BarSlider {
            value: root.volume / 100
            color: root.paint
            onMoved: (value) => {
                if (root.sink?.audio) {
                    root.sink.audio.muted = false;
                    root.sink.audio.volume = value;
                }
            }
        }

    }

    PwObjectTracker {
        objects: [root.sink, root.source]
    }
}