/**
 * TransitionContainer.qml
 * ------------------------------------------------------------
 * Provides reusable opening and closing animations for Dashboard panels,
 * popups and dialogs.
 *
 * RESPONSIBILITY:
 * - Supports Fade, Slide, Scale, Zoom, Slide Up and Pop.
 * - Reads the selected transition style from Theme.
 * - Respects global animation settings and duration.
 * - Keeps transition presets in one central location.
 * - Supports reversing interrupted animations.
 * - Exposes transition state for window visibility.
 * - Provides a distinct overshoot effect for Pop.
 *
 * HOW TO MODIFY:
 * - Change the default preset values to adjust movement
 *   distance, scale and opacity.
 * - Change animationDuration in Appearance > Effects.
 * - Change transitionStyle in Appearance > Effects.
 * - To extend it:
 *     1. Add a new entry to transitionPresets.
 *     2. Add the new style to AppearanceSettingsService.qml.
 *     3. Add the new style to EffectsPage.qml.
 *     4. All components using TransitionContainer will
 *        automatically support the new transition.
 *
 * NOTE:
 * - This component animates its own visual content.
 * - Parent PanelWindow visibility must be controlled separately.
 * - Use windowActive to keep the window visible until the
 *   closing animation has completed.
 * - Existing surface opacity and shadow settings are unchanged.
 * - Interrupted transitions continue from their current state.
 * - Pop uses a separate scale curve with a small overshoot.
 */

import "../appearance" as Style
import QtQuick

Item {
    id: root

    // Controls whether the container should be open.
    property bool isOpen: false
    // Tracks the current transition progress.
    // 0 = fully closed, 1 = fully open.
    property real transitionProgress: 0
    // Indicates whether the container is animating.
    readonly property bool isAnimating: transitionAnimation.running
    // Indicates whether the parent window should remain visible.
    readonly property bool windowActive: root.isOpen || root.transitionProgress > 0
    // Defines the selected transition style.
    readonly property string transitionStyle: Style.Theme.transitionStyle
    // Defines whether transitions are enabled.
    readonly property bool animationsEnabled: Style.Theme.animationsEnabled
    // Defines the global transition duration.
    readonly property int animationDuration: Style.Theme.animationDuration
    // Delays opening newly mapped Wayland windows.
    readonly property int openDelay: 32
    // Controls how far Pop grows beyond its final size.
    readonly property real popOvershoot: 1.1
    // Central definitions for all supported transition styles.
    // Values describe the container's fully closed appearance.
    readonly property var transitionPresets: ({
        "fade": {
            "opacity": 0,
            "scale": 1,
            "offsetX": 0,
            "offsetY": 0
        },
        "slide": {
            "opacity": 0,
            "scale": 1,
            "offsetX": 0,
            "offsetY": -100
        },
        "scale": {
            "opacity": 0,
            "scale": 0.7,
            "offsetX": 0,
            "offsetY": 0
        },
        "zoom": {
            "opacity": 0,
            "scale": 1.3,
            "offsetX": 0,
            "offsetY": 0
        },
        "slideUp": {
            "opacity": 0,
            "scale": 1,
            "offsetX": 0,
            "offsetY": 100
        },
        "pop": {
            "opacity": 0,
            "scale": 0.5,
            "offsetX": 0,
            "offsetY": 0
        }
    })
    // Returns the selected preset or Fade as a fallback.
    readonly property var activePreset: root.transitionPresets[root.transitionStyle] || root.transitionPresets["fade"]
    // Calculates the scale for the selected transition.
    // Pop overshoots during opening and reverses smoothly on closing.
    readonly property real animatedScale: {
        const progress = Math.max(0, Math.min(1, root.transitionProgress));
        const startScale = root.activePreset.scale;
        if (root.transitionStyle !== "pop")
            return startScale + (1 - startScale) * progress;

        // Grow beyond the final size near the end of the transition.
        const peakProgress = 0.75;
        if (progress <= peakProgress)
            return startScale + (root.popOvershoot - startScale) * (progress / peakProgress);

        // Settle back to the final size.
        return root.popOvershoot + (1 - root.popOvershoot) * ((progress - peakProgress) / (1 - peakProgress));
    }

    // Notifies consumers when the opening animation completes.
    signal opened()
    // Notifies consumers when the closing animation completes.
    signal closed()

    // Starts a transition towards the requested state.
    function animateTo(opening) {
        const targetProgress = opening ? 1 : 0;
        // Stop the previous transition to allow direction changes.
        transitionAnimation.stop();
        // Immediately apply the final state when animations are disabled.
        if (!root.animationsEnabled) {
            root.transitionProgress = targetProgress;
            if (opening)
                root.opened();
            else
                root.closed();
            return ;
        }
        // Avoid unnecessary animations.
        if (Math.abs(root.transitionProgress - targetProgress) < 0.0001) {
            root.transitionProgress = targetProgress;
            return ;
        }
        // Continue from the current progress when interrupted.
        transitionAnimation.from = root.transitionProgress;
        transitionAnimation.to = targetProgress;
        // Shorten the duration when only part of the transition remains.
        transitionAnimation.duration = Math.max(1, Math.round(root.animationDuration * Math.abs(targetProgress - root.transitionProgress)));
        transitionAnimation.start();
    }

    // Starts the opening transition.
    function open() {
        // Avoid restarting an opening transition unnecessarily.
        if (root.isOpen)
            return ;

        // Check whether the container is fully closed.
        const wasClosed = root.transitionProgress <= 0;
        root.isOpen = true;
        // Give newly shown Wayland windows time to become visible.
        // Skip the delay when reversing an ongoing closing transition.
        if (root.animationsEnabled && wasClosed) {
            openTimer.restart();
        } else {
            openTimer.stop();
            root.animateTo(true);
        }
    }

    // Starts the closing transition.
    function close() {
        // Cancel a pending opening transition.
        openTimer.stop();
        // Avoid restarting a closing transition unnecessarily.
        if (!root.isOpen && !transitionAnimation.running)
            return ;

        root.isOpen = false;
        root.animateTo(false);
    }

    // Toggles between opening and closing.
    function toggle() {
        if (root.isOpen)
            root.close();
        else
            root.open();
    }

    // Exposes the content's current opacity.
    opacity: root.activePreset.opacity + (1 - root.activePreset.opacity) * root.transitionProgress
    // Scales the content around its center.
    transformOrigin: Item.Center
    scale: root.animatedScale
    onAnimationsEnabledChanged: {
        if (!root.animationsEnabled) {
            openTimer.stop();
            transitionAnimation.stop();
            root.transitionProgress = root.isOpen ? 1 : 0;
        }
    }

    // Animates the shared progress value.
    NumberAnimation {
        id: transitionAnimation

        target: root
        property: "transitionProgress"
        duration: root.animationDuration
        easing.type: Easing.InOutCubic
        onFinished: {
            if (root.isOpen)
                root.opened();
            else
                root.closed();
        }
    }

    // Delays opening slightly to support Wayland window mapping.
    Timer {
        id: openTimer

        interval: root.openDelay
        repeat: false
        onTriggered: {
            if (root.isOpen)
                root.animateTo(true);

        }
    }

    // Moves the content according to the selected preset.
    transform: Translate {
        x: root.activePreset.offsetX * (1 - root.transitionProgress)
        y: root.activePreset.offsetY * (1 - root.transitionProgress)
    }

}
