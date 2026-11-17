/**
 * NotificationService.qml
 * ------------------------------------------------------------
 * Notification daemon for the shell.
 *
 * RESPONSIBILITY:
 * - Receives every desktop notification (Discord, Signal,
 *   notify-send, the Control Menu, …) through D-Bus.
 * - Keeps the notifications shown as popups and a short history.
 * - Works out the right icon for each notification.
 * - Reads its settings from "notifications" in
 *   state/appearance.json, live like the rest of the theme.
 * - SETTINGS (state/appearance.json › "notifications"):
 * - "position": "top-right", "top-left", "bottom-right",
 *   "bottom-left", "top" or "bottom"
 * - "width": card width in px
 * - "timeout": ms on screen when the app does not say (0 = stay)
 * - "maxVisible": most popups at once
 * - "margin": distance from the screen edge in px
 * - "iconSize": size of the icon box in px
 * - "bodyLines": most lines of body text
 * - "showProgress": false hides the countdown line
 * - "doNotDisturb": true hides popups (saved by setDoNotDisturb)
 *
 * NOTE:
 * - Only one notification daemon can run. Stop dunst, mako or
 *   swaync, or this service gets no notifications.
 * - Critical notifications stay until they are clicked.
 * - A popup that times out stays in history; clicking or
 *   dismissing removes it everywhere.
 */

import "../appearance" as Style
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
pragma Singleton

Singleton {
    id: root

    // Settings from state/appearance.json, with defaults.
    readonly property var settings: (Style.Appearance.data && Style.Appearance.data.notifications) || ({
    })
    readonly property string position: ["top-right", "top-left", "bottom-right", "bottom-left", "top", "bottom"].includes(settings.position) ? settings.position : "top-right"
    readonly property int width: readInt("width", 260, 700, 360)
    readonly property int timeout: readInt("timeout", 0, 60000, 5000)
    readonly property int maxVisible: readInt("maxVisible", 1, 10, 5)
    readonly property int margin: readInt("margin", 0, 100, 12)
    readonly property int iconSize: readInt("iconSize", 16, 96, 36)
    readonly property int bodyLines: readInt("bodyLines", 1, 20, 3)
    readonly property bool showProgress: root.settings.showProgress !== false
    // Notifications shown as popups, newest first.
    property var popups: []
    // Recent notifications, newest first (Notification Center window).
    property var history: []
    // Most notifications kept in history.
    property int historyLimit: 50
    // When each notification arrived (notification id -> ms since epoch),
    // for "2 min" in the Notification Center window.
    property var receivedAt: ({
    })
    // Hides popups while true (Do Not Disturb); history still fills.
    // Critical notifications are still shown.
    readonly property bool doNotDisturb: root.settings.doNotDisturb === true

    // Returns an integer setting in range, otherwise the fallback.
    function readInt(key, minimum, maximum, fallback) {
        const value = root.settings[key];
        return Number.isInteger(value) && value >= minimum && value <= maximum ? value : fallback;
    }

    // How long a notification stays, in ms; 0 means until clicked.
    function lifetime(notification) {
        if (notification.urgency === NotificationUrgency.Critical)
            return 0;

        if (notification.expireTimeout > 0)
            return notification.expireTimeout;

        return root.timeout;
    }

    // Finds the best icon source for a notification, or "".
    // Order: the app's own icon or file, its desktop entry, its name.
    function iconFor(notification) {
        const icon = notification.appIcon || "";
        if (icon.startsWith("/") || icon.startsWith("file://") || icon.startsWith("image://"))
            return icon.startsWith("/") ? "file://" + icon : icon;

        const candidates = [];
        if (icon !== "")
            candidates.push(icon);

        const entryId = notification.desktopEntry || "";
        if (entryId !== "") {
            const entry = DesktopEntries.byId(entryId);
            if (entry && entry.icon)
                candidates.push(entry.icon);

            candidates.push(entryId);
        }
        const name = (notification.appName || "").toLowerCase();
        if (name !== "") {
            if (typeof DesktopEntries.heuristicLookup === "function") {
                const guess = DesktopEntries.heuristicLookup(notification.appName);
                if (guess && guess.icon)
                    candidates.push(guess.icon);

            }
            candidates.push(name, name.replace(/\s+/g, "-"), name + "-desktop");
        }
        for (const candidate of candidates) {
            const path = Quickshell.iconPath(candidate, true);
            if (path !== "")
                return path;

        }
        return "";
    }

    // Short age of a notification, e.g. "now", "5 min", "2 h", "3 d".
    // now: the current time in ms, so the caller decides how often it updates.
    function ageText(notification, now) {
        const time = root.receivedAt[notification.id];
        if (!time)
            return "";

        const minutes = Math.floor((now - time) / 60000);
        if (minutes < 1)
            return "now";

        if (minutes < 60)
            return minutes + " min";

        if (minutes < 1440)
            return Math.floor(minutes / 60) + " h";

        return Math.floor(minutes / 1440) + " d";
    }

    // Turns Do Not Disturb on or off and saves it.
    function setDoNotDisturb(enabled) {
        Style.Appearance.setValue("notifications", "doNotDisturb", enabled);
        if (enabled)
            root.popups = root.popups.filter((item) => {
            return item.urgency === NotificationUrgency.Critical;
        });

    }

    // Removes a popup without closing the notification.
    function hidePopup(notification) {
        root.popups = root.popups.filter((item) => {
            return item !== notification;
        });
    }

    // Closes a notification everywhere.
    function dismiss(notification) {
        root.hidePopup(notification);
        root.history = root.history.filter((item) => {
            return item !== notification;
        });
        notification.dismiss();
    }

    // Runs the notification's default action, then closes it.
    function activate(notification) {
        // actions is a QML list, so it is searched with an index.
        const actions = notification.actions;
        for (let i = 0; i < actions.length; i++) {
            if (actions[i].identifier === "default") {
                actions[i].invoke();
                break;
            }
        }
        root.dismiss(notification);
    }

    // Closes every notification.
    function clearAll() {
        for (const notification of root.history.slice()) notification.dismiss()
        root.popups = [];
        root.history = [];
    }

    // Receives notifications from D-Bus.
    NotificationServer {
        id: server

        keepOnReload: true
        actionsSupported: true
        actionIconsSupported: false
        bodyMarkupSupported: false
        bodyHyperlinksSupported: false
        bodyImagesSupported: false
        imageSupported: true
        persistenceSupported: true
        onNotification: (notification) => {
            notification.tracked = true;
            const times = Object.assign({
            }, root.receivedAt);
            times[notification.id] = Date.now();
            root.receivedAt = times;
            // Removes the notification when the app or a dismiss closes it.
            notification.closed.connect(() => {
                root.hidePopup(notification);
                root.history = root.history.filter((item) => {
                    return item !== notification;
                });
            });
            root.history = [notification].concat(root.history).slice(0, root.historyLimit);
            if (!root.doNotDisturb || notification.urgency === NotificationUrgency.Critical)
                root.popups = [notification].concat(root.popups).slice(0, root.maxVisible);

        }
    }

}
