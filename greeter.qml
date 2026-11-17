/**
 * greeter.qml
 * ------------------------------------------------------------
 * The login screen (greetd): picks the user and session and logs in. How it
 * looks is one of the login styles in login/styles/ (login/Styles.js).
 *
 * HOW TO MODIFY:
 * - Pick the style and background in Control Menu › Style › Greeter; that
 *   writes greeter.json and copies everything with scripts/sync-greeter.sh to
 *   /etc/greetd/quickshell (next to login/).
 * - ADD A SESSION TO HIDE: put its file name from /usr/share/wayland-sessions
 *   in hiddenSessions.
 *
 * NOTE:
 * - Test it: qs -p ~/.config/quickshell/greeter.qml. Outside greetd it runs in
 *   TEST MODE: any password is accepted and nothing is launched; Esc on an
 *   empty field or "Close test" closes it.
 * - Style and background come from greeter.json next to this file, written
 *   by scripts/sync-greeter.sh (a preview builds its own copy in /tmp with
 *   sync-greeter.sh --preview, so a preview never needs a sync).
 * - Keys: Esc = clear / close menus, Ctrl+← / Ctrl+→ = switch user.
 */

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd
import "login"
import "login/Styles.js" as Styles

ShellRoot {
    id: root

    readonly property string stateFile: "/var/cache/qs-greeter/last"
    readonly property bool testMode: !Greetd.available

    // --- Look: style and background from greeter.json ---
    // {"style": "classic", "background": "background.jpg", "colors": {...}}
    property var config: ({
    })
    readonly property var style: Styles.find(root.config.style ?? "")
    // File URL of the background: a full path (/var/lib/qs-greeter/wallpaper,
    // your wallpaper) or a file next to this one (a preview), "" for none.
    readonly property string background: {
        const name = root.config.background ?? "";
        if (!root.style.usesBackground || name === "")
            return "";

        return name.startsWith("/") ? "file://" + name : Qt.resolvedUrl(name).toString();
    }

    // --- Data ---------------------------------------------------------------
    property var users: []          // [{ name, display }]
    property var sessions: []       // [{ id, name, type, exec, desktops }]
    // ADD A SESSION TO HIDE: put its file name from /usr/share/wayland-sessions here
    property var hiddenSessions: ["hyprland-uwsm"]
    property int userIndex: 0
    property int sessionIndex: 0
    property bool manualUser: false
    property string manualText: ""
    property string lastUser: ""
    property string lastSession: ""

    readonly property string currentUser: manualUser ? manualText : (users[userIndex]?.name ?? "")
    readonly property var currentSession: sessions[sessionIndex] ?? null

    // --- Auth state -----------------------------------------------------------
    property bool busy: false
    property bool awaitingPrompt: false
    property string promptText: ""
    property string pendingPassword: ""
    property int failures: 0
    property string message: testMode ? "Test mode: nothing is logged in" : ""
    property bool messageIsError: false

    // which menu is open: "", "user", "session"
    property string openMenu: ""

    // 0 = visible, 1 = black
    property real fade: 1

    signal clearPassword()
    signal shake()
    signal focusManualUser()

    // --- Helpers ------------------------------------------------------------
    function selectRemembered() {
        const u = users.findIndex(x => x.name === lastUser)
        if (u >= 0) userIndex = u
        const se = sessions.findIndex(x => x.id === lastSession)
        if (se >= 0) sessionIndex = se
        else {
            const h = sessions.findIndex(x => x.id.toLowerCase().startsWith("hyprland"))
            if (h >= 0) sessionIndex = h
        }
    }

    function cycleUser(step) {
        if (manualUser || users.length < 2 || busy) return
        userIndex = (userIndex + step + users.length) % users.length
        resetAuth()
    }

    function resetAuth() {
        if (!testMode && (busy || awaitingPrompt)) Greetd.cancelSession()
        busy = false
        awaitingPrompt = false
        promptText = ""
        pendingPassword = ""
        failures = 0
        messageIsError = false
        message = testMode ? "Test mode: nothing is logged in" : ""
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

    // greetd joins these words with spaces and runs them with /bin/sh -c,
    // so give a plain command line. Never wrap it in another "sh -c":
    // the quotes are lost and only "exec" would run.
    function sessionCommand(session) {
        if (session.type === "x11")
            return ["startx", "/usr/bin/env", session.exec]
        if (session.exec.includes("gnome-session"))
            return ["dbus-run-session", session.exec]
        // Log the session's output to your own cache folder, for debugging
        return [session.exec, ">", "$HOME/.cache/session.log", "2>&1"]
    }

    function sessionEnv(session) {
        const env = ["XDG_SESSION_TYPE=" + session.type, "XDG_SESSION_DESKTOP=" + session.id]
        if (session.desktops !== "")
            env.push("XDG_CURRENT_DESKTOP=" + session.desktops)
        return env
    }

    function submit(text) {
        if (busy) return

        if (awaitingPrompt) {
            awaitingPrompt = false
            busy = true
            Greetd.respond(text)
            clearPassword()
            return
        }

        if (currentUser === "") { fail("Enter a user name"); return }
        if (!currentSession) { fail("No session found"); return }

        busy = true
        messageIsError = false
        message = ""
        openMenu = ""

        if (testMode) {
            fakeLogin.start()
            return
        }
        pendingPassword = text
        Greetd.createSession(currentUser)
    }

    // --- greetd ---------------------------------------------------------------
    Connections {
        target: Greetd

        function onAuthMessage(text, error, responseRequired, echoResponse) {
            if (error) {
                root.messageIsError = true
                root.message = text
            }
            if (!responseRequired) {
                if (!error && text !== "") {
                    root.messageIsError = false
                    root.message = text
                }
                return
            }
            if (root.pendingPassword !== "") {
                Greetd.respond(root.pendingPassword)
                root.pendingPassword = ""
            } else {
                root.busy = false
                root.awaitingPrompt = true
                root.promptText = text.replace(/:\s*$/, "")
                root.clearPassword()
            }
        }

        function onAuthFailure(text) {
            root.failures += 1
            root.fail(root.failures > 1 ? `Wrong password (${root.failures})` : "Wrong password")
        }

        function onError(text) {
            Greetd.cancelSession()
            root.fail("Error: " + text)
        }

        function onReadyToLaunch() {
            root.message = "Starting " + root.currentSession.name + "…"
            Quickshell.execDetached(["sh", "-c",
                'mkdir -p "$(dirname "$0")" && printf "%s\\n%s\\n" "$1" "$2" > "$0"',
                root.stateFile, root.currentUser, root.currentSession.id])
            launchAnimation.restart()
        }
    }

    // Fade to black, then hand over to the session
    SequentialAnimation {
        id: launchAnimation
        NumberAnimation { target: root; property: "fade"; to: 1; duration: Style.fadeOut; easing.type: Easing.InCubic }
        ScriptAction {
            script: Greetd.launch(root.sessionCommand(root.currentSession), root.sessionEnv(root.currentSession))
        }
    }

    // Fade in at start
    NumberAnimation {
        running: true
        target: root
        property: "fade"
        from: 1
        to: 0
        duration: Style.fadeIn
        easing.type: Easing.OutCubic
    }

    // Test mode: pretend, fade out and back in
    SequentialAnimation {
        id: fakeLogin
        PauseAnimation { duration: 500 }
        NumberAnimation { target: root; property: "fade"; to: 1; duration: Style.fadeOut; easing.type: Easing.InCubic }
        ScriptAction {
            script: {
                root.busy = false
                root.message = `Test mode: ${root.currentUser} → ${root.currentSession.name}`
                root.clearPassword()
            }
        }
        NumberAnimation { target: root; property: "fade"; to: 0; duration: Style.fadeIn; easing.type: Easing.OutCubic }
    }

    // --- Data sources ---------------------------------------------------------
    Process {
        running: true
        command: ["getent", "passwd"]
        stdout: StdioCollector {
            onStreamFinished: {
                const list = []
                for (const line of text.split("\n")) {
                    const f = line.split(":")
                    const uid = parseInt(f[2])
                    if (f.length < 7 || uid < 1000 || uid >= 60000) continue
                    if (/(nologin|false)$/.test(f[6])) continue
                    const gecos = (f[4] ?? "").split(",")[0]
                    list.push({ name: f[0], display: gecos !== "" ? gecos : f[0] })
                }
                root.users = list
                root.manualUser = list.length === 0
                root.selectRemembered()
            }
        }
    }

    Process {
        running: true
        command: ["sh", "-c", `
            for f in /usr/share/wayland-sessions/*.desktop /usr/share/xsessions/*.desktop; do
                [ -f "$f" ] || continue
                case "$f" in */wayland-sessions/*) t=wayland ;; *) t=x11 ;; esac
                g() { grep -m1 "^$1=" "$f" | cut -d= -f2-; }
                [ "$(g NoDisplay)" = true ] && continue
                [ "$(g Hidden)" = true ] && continue
                printf '%s\\t%s\\t%s\\t%s\\t%s\\n' "$(basename "$f" .desktop)" "$t" "$(g Name)" "$(g Exec)" "$(g DesktopNames)"
            done`]
        stdout: StdioCollector {
            onStreamFinished: {
                const list = []
                for (const line of text.split("\n")) {
                    const f = line.split("\t")
                    if (f.length < 5 || f[3] === "") continue
                    if (root.hiddenSessions.includes(f[0])) continue 
                    list.push({
                        id: f[0],
                        type: f[1],
                        name: f[2] !== "" ? f[2] : f[0],
                        exec: f[3].replace(/\s*%[a-zA-Z]/g, ""),
                        desktops: f[4].replace(/;$/, "").replace(/;/g, ":")
                    })
                }
                root.sessions = list
                root.selectRemembered()
            }
        }
    }

    Process {
        running: true
        command: ["cat", root.stateFile]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n")
                root.lastUser = lines[0] ?? ""
                root.lastSession = lines[1] ?? ""
                root.selectRemembered()
            }
        }
    }

    // greeter.json next to this file (written by scripts/sync-greeter.sh).
    // Its colors are handed to login/Style.qml like the lock screen's theme.
    FileView {
        path: Qt.resolvedUrl("greeter.json").toString().replace("file://", "")
        printErrors: false
        onLoaded: {
            try {
                root.config = JSON.parse(text());
                if (root.config.colors)
                    Style.theme = root.config.colors;

            } catch (error) {
                console.warn("greeter: could not read greeter.json:", error);
            }
        }
    }

    // Turn the screens off after a minute without input
    ScreenIdle {
        active: !root.testMode
        timeout: 60
    }

    // --- One window per screen ------------------------------------------------
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: window

            required property ShellScreen modelData
            readonly property bool primary: modelData.name === (Quickshell.screens[0]?.name ?? "")

            screen: modelData
            color: Style.background
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: !primary ? WlrKeyboardFocus.None
                                       : root.testMode ? WlrKeyboardFocus.OnDemand
                                       : WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "greeter"

            // The chosen style (login/styles/), the same on every screen;
            // only the first screen gets the login form.
            Loader {
                anchors.fill: parent
                source: "login/styles/" + root.style.file
                onLoaded: {
                    item.ctl = root;
                    item.lock = false;
                    item.primary = Qt.binding(() => window.primary);
                    item.background = Qt.binding(() => root.background);
                }
            }

            FadeOverlay {
                level: root.fade
            }
        }
    }
}
