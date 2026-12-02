import "../.."
import "../../../appearance"
import "../../components"
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

/**
 * privacy/Module.qml
 * ------------------------------------------------------------
 * Shows when an app uses the microphone, the camera or shares the screen.
 * Hidden when nothing is in use.
 * Reads PipeWire's streams:
 *   microphone  an app recording audio      (media.class Stream/Input/Audio)
 *   camera      an app reading a camera     (Stream/Input/Video, not the screen)
 *   screen      Hyprland's screen sharing   (a node named xdph-*)
 * Tracks every PipeWire node, so their properties (media.class) are known.
 *
 * Category: Sound and media (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "red"
    readonly property var nodes: Array.from(Pipewire.nodes.values)
    readonly property bool screen: root.nodes.some((node) => {
        return String(node.properties["node.name"] || "").startsWith("xdph");
    })
    readonly property bool mic: root.nodes.some((node) => {
        return root.classOf(node) === "Stream/Input/Audio" && !root.appOf(node).includes("quickshell");
    })
    readonly property bool camera: !root.screen && root.nodes.some((node) => {
        return root.classOf(node) === "Stream/Input/Video";
    })

    // An app's own name, to skip Quickshell's own streams.
    function appOf(node) {
        return String(node.properties["application.name"] || "").toLowerCase();
    }

    function classOf(node) {
        return String(node.properties["media.class"] || "");
    }

    visible: root.mic || root.camera || root.screen
    // One glyph per thing in use.
    icon: [root.mic ? "\u{F036C}" : "", root.camera ? "\u{F05A0}" : "", root.screen ? "\u{F0379}" : ""].filter((glyph) => {
        return glyph !== "";
    }).join(" ")
    textIcon: "rec"
    iconColor: Theme.named("red")

    // PipeWire only fills in node properties for tracked nodes.
    PwObjectTracker {
        objects: root.nodes
    }

}
