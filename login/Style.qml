import QtQuick
import Quickshell
pragma Singleton

// Shared look for the greeter and the lock screen.
// Background and text stay black and white (the minimal design);
// accent, error and warning colours come from your Theme singleton.
//
// The lock screen hands Theme in (see lock/Lock.qml). The greeter
// runs without your theme, so it uses the colours after ?? below.
// If a property name differs in your Theme.qml, change it here.
Singleton {
    // Makes everything bigger or smaller. 1.0 = original size.
    readonly property real s: 0.9
    // Set by lock/Lock.qml; stays null in the greeter
    property var theme: null
    // --- Fixed: the minimal black design ---
    readonly property color background: "#000000"
    readonly property color text: "#ffffff"
    readonly property color muted: "#9a9a9a"
    readonly property color dim: "#555555"
    readonly property color surface: "#1a1a1a"
    readonly property color surfaceHover: "#2a2a2a"
    readonly property color menu: "#111111"
    readonly property color border: "#333333"
    // --- From your Theme ---
    readonly property color accent: theme?.accent ?? theme?.primary ?? "#0082fc"
    readonly property color error: theme?.error ?? "#ff5555"
    readonly property color warning: theme?.warning ?? "#ffd700"
    readonly property color success: theme?.success ?? "#50fa7b"
    readonly property string font: "JetBrainsMono Nerd Font"
    // Animation lengths (ms)
    readonly property int fadeIn: 350
    readonly property int fadeOut: 450

    function px(n) {
        return n * s;
    }

}
