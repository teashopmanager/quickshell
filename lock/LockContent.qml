/**
 * LockContent.qml
 * ------------------------------------------------------------
 * What the lock screen shows on one screen: the login style chosen in
 * Control Menu › Style › Greeter (login/styles/), in lock mode: your avatar
 * and name and the password field, no user or session picker.
 *
 * HOW TO MODIFY:
 * - Pick the style in Control Menu › Style › Greeter; the lock screen follows
 *   at once (only the greeter needs a sync). The background is your wallpaper
 *   (Style › Background).
 * - Change a style in login/styles/<Name>.qml.
 *
 * NOTE:
 * - Reads "greeter": { "style" } from state/appearance.json.
 * - The first screen gets the form; other screens only a clock.
 */

import "../appearance"
import "../login"
import "../login/Styles.js" as Styles
import QtQuick

Item {
    id: content

    required property var lockRoot
    property bool primary: true
    property bool preview: false
    // The wallpaper swww shows now, as a file URL ("" while unknown).
    property string wallpaper: ""

    readonly property var settings: Appearance.data?.greeter ?? ({
    })
    readonly property var style: Styles.find(content.settings.style ?? "")
    // The wallpaper, for styles that show one.
    readonly property string background: content.style.usesBackground ? content.wallpaper : ""

    Loader {
        anchors.fill: parent
        source: "../login/styles/" + content.style.file
        onLoaded: {
            item.ctl = content.lockRoot;
            item.lock = true;
            item.primary = Qt.binding(() => content.primary);
            item.background = Qt.binding(() => content.background);
        }
    }

    FadeOverlay {
        level: content.lockRoot.fade
    }
}
