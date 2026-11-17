/**
 * LoginForm.qml
 * ------------------------------------------------------------
 * The login form every style uses: who (UserPicker), the password field,
 * the message line and the Caps Lock warning.
 *
 * HOW TO MODIFY:
 * - Hide the user row with showUser: false (a style can show it itself).
 * - Change the field in PasswordField.qml.
 *
 * NOTE:
 * - ctl is the greeter (greeter.qml, lock: false) or the lock screen
 *   (lock/Lock.qml, lock: true). Both provide: busy, awaitingPrompt,
 *   promptText, message, messageIsError, submit(text) and the signals
 *   clearPassword() and shake(). The greeter also has users, userIndex,
 *   manualUser, manualText, currentUser, sessions, sessionIndex,
 *   currentSession, openMenu, testMode, cycleUser(), resetAuth() and
 *   focusManualUser(); the lock screen has user, previewing and unlock().
 * - Keys: Enter logs in, Esc closes menus / clears (and closes a test or
 *   preview when there is nothing left to clear), Ctrl+← / Ctrl+→ switch user.
 * - corner (LoginCorner) lets Esc close its power menu too.
 */

import QtQuick

Column {
    id: root

    property var ctl: null
    property bool lock: false
    // Only the first screen takes the keyboard.
    property bool primary: true
    property bool showUser: true
    property var corner: null
    readonly property bool testing: root.lock ? root.ctl.previewing : root.ctl.testMode

    // Gives the password field the keyboard.
    function focusPassword() {
        passwordField.forceActiveFocus();
    }

    // Closes open menus and focuses the password field (a click on empty space).
    function dismiss() {
        if (!root.lock)
            root.ctl.openMenu = "";

        if (root.corner)
            root.corner.powerOpen = false;

        root.focusPassword();
    }

    spacing: 0

    Connections {
        target: root.ctl

        function onClearPassword() {
            if (root.primary)
                passwordField.clear();

        }

        function onShake() {
            if (root.primary)
                passwordField.shake();

        }
    }

    CapsLockWatcher {
        id: caps

        watching: root.primary && root.visible
    }

    UserPicker {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.showUser
        ctl: root.ctl
        lock: root.lock
        onPasswordFocusRequested: root.focusPassword()
    }

    Item {
        width: 1
        height: Style.px(14)
        visible: root.showUser
    }

    PasswordField {
        id: passwordField

        anchors.horizontalCenter: parent.horizontalCenter
        focus: root.primary
        busy: root.ctl.busy
        error: root.ctl.messageIsError
        prompt: root.ctl.awaitingPrompt ? root.ctl.promptText : "Password"
        onAccepted: root.ctl.submit(text)
        Keys.onEscapePressed: {
            const menuOpen = (!root.lock && root.ctl.openMenu !== "") || (root.corner && root.corner.powerOpen);
            if (menuOpen) {
                root.dismiss();
            } else if (text !== "") {
                text = "";
            } else if (root.testing) {
                if (root.lock)
                    root.ctl.unlock();
                else
                    Qt.quit();
            } else if (!root.lock) {
                root.ctl.resetAuth();
            }
        }
        Keys.onPressed: (event) => {
            if (!root.lock && (event.modifiers & Qt.ControlModifier)) {
                if (event.key === Qt.Key_Left) {
                    root.ctl.cycleUser(-1);
                    event.accepted = true;
                }
                if (event.key === Qt.Key_Right) {
                    root.ctl.cycleUser(1);
                    event.accepted = true;
                }
            }
        }
        Component.onCompleted: {
            if (root.primary)
                forceActiveFocus();

        }
    }

    Item {
        width: 1
        height: Style.px(16)
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: text !== ""
        text: root.ctl.message
        color: root.ctl.messageIsError ? Style.error : Style.muted
        font.family: Style.font
        font.pixelSize: Style.px(18)
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        visible: caps.active
        topPadding: Style.px(6)
        text: "󰘲  Caps Lock on"
        color: Style.warning
        font.family: Style.font
        font.pixelSize: Style.px(18)
    }
}
