/**
 * Lock.qml
 * ------------------------------------------------------------
 * The lock screen: one surface per screen with the login style chosen in
 * Control Menu › Style › Greeter (in lock mode: only your password), and
 * PAM to check the password. Added in shell.qml with Lock {}.
 *
 * HOW TO MODIFY:
 * - Change the look in Control Menu › Style › Greeter (style and background);
 *   see LockContent.qml.
 * - Change how long until the screens turn off after locking in ScreenIdle below.
 *
 * NOTE:
 * - qs ipc -p ~/.config/quickshell call lock lock       locks now
 *   qs ipc -p ~/.config/quickshell call lock preview    a safe preview (a normal
 *   window; Esc on an empty field, "Close" or your password closes it)
 *   qs ipc -p ~/.config/quickshell call lock isLocked   true / false
 * - wallpaper is the image swww/awww shows now, used when the background is
 *   "desktop".
 */

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import "../login"
import "../appearance"

Scope {
    id: root

    readonly property string user: Quickshell.env("USER") ?? ""

    property bool previewing: false
    readonly property bool shown: sessionLock.locked || previewing

    // --- Auth state ---
    property bool busy: false
    property bool awaitingPrompt: false
    property string promptText: ""
    property string pendingPassword: ""
    property int failures: 0
    property string message: ""
    property bool messageIsError: false

    // --- Fade (0 = content visible, 1 = black) ---
    property real fade: 1

    // --- Wallpaper: the image swww/awww is showing right now ---
    property string wallpaper: ""

    signal clearPassword()
    signal shake()

    // Give the shared components your theme colours (see Component.onCompleted below)

    function lockNow() {
        if (sessionLock.locked) return
        refreshWallpaper()
        previewing = false
        reset()
        fade = 1
        sessionLock.locked = true
        fadeInAnimation.restart()
    }

    function openPreview() {
        if (sessionLock.locked) return
        refreshWallpaper()
        reset()
        fade = 1
        previewing = true
        fadeInAnimation.restart()
    }

    // Asks swww (or awww, its new name) which image is displayed.
    function refreshWallpaper() {
        if (!wallpaperReader.running)
            wallpaperReader.running = true
    }

    function unlock() {
        fadeOutAnimation.restart()
    }

    function reset() {
        if (pam.active) pam.abort()
        busy = false
        awaitingPrompt = false
        promptText = ""
        pendingPassword = ""
        failures = 0
        message = ""
        messageIsError = false
        clearPassword()
    }

    function fail(text) {
        busy = false
        awaitingPrompt = false
        promptText = ""
        pendingPassword = ""
        messageIsError = true
        message = text
        clearPassword()
        shake()
    }

    function submit(text) {
        if (busy) return

        // Answer an extra prompt (e.g. a 2FA code or fingerprint question)
        if (awaitingPrompt && pam.responseRequired) {
            awaitingPrompt = false
            busy = true
            pam.respond(text)
            clearPassword()
            return
        }

        busy = true
        messageIsError = false
        message = ""
        pendingPassword = text
        if (!pam.start()) fail("Could not start authentication")
    }

    // --- PAM ------------------------------------------------------------------
    PamContext {
        id: pam
        // Uses /etc/pam.d/login (the default), like most lock screens.

        onPamMessage: {
            if (responseRequired) {
                if (root.pendingPassword !== "") {
                    respond(root.pendingPassword)
                    root.pendingPassword = ""
                } else {
                    root.busy = false
                    root.awaitingPrompt = true
                    root.promptText = message.replace(/:\s*$/, "")
                    root.clearPassword()
                }
            } else if (message !== "") {
                // e.g. "Place your finger on the reader"
                root.messageIsError = messageIsError
                root.message = message
            }
        }

        onCompleted: result => {
            if (result === PamResult.Success) {
                root.busy = false
                root.message = ""
                root.unlock()
            } else {
                root.failures += 1
                root.fail(root.failures > 1 ? `Wrong password (${root.failures})` : "Wrong password")
            }
        }
    }

    // --- Wallpaper reader -----------------------------------------------------------
    Process {
        id: wallpaperReader

        command: ["sh", "-c", "swww query 2>/dev/null || awww query 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                // e.g. "DP-1: 2560x1440, scale: 1, currently displaying: image: /path/to/img.jpg"
                const match = text.match(/image:\s*(.+)$/m)
                if (match)
                    root.wallpaper = "file://" + match[1].trim()
            }
        }
    }

    // Reads the wallpaper once when the shell starts.
    Component.onCompleted: {
        Style.theme = Theme
        refreshWallpaper()
    }

    // --- Fade animations ----------------------------------------------------------
    NumberAnimation {
        id: fadeInAnimation
        target: root
        property: "fade"
        to: 0
        duration: Style.fadeIn
        easing.type: Easing.OutCubic
    }

    SequentialAnimation {
        id: fadeOutAnimation
        NumberAnimation {
            target: root
            property: "fade"
            to: 1
            duration: Style.fadeOut
            easing.type: Easing.InCubic
        }
        ScriptAction {
            script: {
                sessionLock.locked = false
                root.previewing = false
            }
        }
    }

    // --- The real lock: one surface per screen ------------------------------------
    WlSessionLock {
        id: sessionLock

        WlSessionLockSurface {
            id: surface
            color: Style.background

            LockContent {
                anchors.fill: parent
                lockRoot: root
                wallpaper: root.wallpaper
                // first screen gets the full card
                primary: (surface.screen?.name ?? "") === (Quickshell.screens[0]?.name ?? "")
            }
        }
    }

    // --- Safe preview window ---------------------------------------------------
    LazyLoader {
        active: root.previewing

        PanelWindow {
            screen: Quickshell.screens[0]
            color: Style.background
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            WlrLayershell.namespace: "lockpreview"

            LockContent {
                anchors.fill: parent
                lockRoot: root
                wallpaper: root.wallpaper
                primary: true
                preview: true
            }
        }
    }

    // --- Turn screens off 30 s after locking ---------------------------------------
    ScreenIdle {
        active: sessionLock.locked
        timeout: 1000
    }

    // --- IPC ------------------------------------------------------------------
    IpcHandler {
        target: "lock"

        function lock(): void { root.lockNow() }
        function preview(): void { root.openPreview() }
        function isLocked(): bool { return sessionLock.locked }
    }
}
