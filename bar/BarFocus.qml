/**
 * BarFocus.qml
 * ------------------------------------------------------------
 * Purpose: a focus session: Do Not Disturb on, a countdown, and if you
 * want, another saved bar while it runs. Everything goes back to how it
 * was when it ends. The focus plugin starts and stops it; it lives here
 * so it keeps running while the bar changes under it.
 *     BarFocus.start()   uses focusMinutes from Plugin settings
 *     BarFocus.stop()    ends early
 *     BarFocus.active, remaining (seconds), total (seconds)
 *
 * HOW TO MODIFY:
 *   Length and bar: Control Menu › Style › Bar › Plugin settings › Focus
 *   ("focusMinutes": 25, "focusBar": "Minimal" in state/bar.json; "" =
 *   keep the bar you have).
 *
 * NOTE:
 * - Do Not Disturb is only turned off at the end if it was off before.
 * - The bar you had is kept in memory, so restarting Quickshell during a
 *   session keeps the focus bar and Do Not Disturb (turn them back by hand).
 */
import QtQuick
import Quickshell
import "../appearance" as Style
pragma Singleton

Singleton {
    id: focus

    property bool active: false
    property int total: 0
    property int remaining: 0
    // When it ends (ms since 1970), so the time stays right during sleep.
    property real endsAt: 0
    // What to put back at the end.
    property bool dndBefore: false
    property var barBefore: null

    // "18:42"
    function clock(seconds) {
        return String(Math.floor(seconds / 60)).padStart(2, "0") + ":" + String(seconds % 60).padStart(2, "0");
    }

    function start() {
        if (focus.active)
            return ;

        const data = Style.Appearance.data || {
        };
        focus.total = Math.max(1, BarStyle.focusMinutes) * 60;
        focus.remaining = focus.total;
        focus.endsAt = Date.now() + focus.total * 1000;
        focus.dndBefore = data.notifications?.doNotDisturb === true;
        Style.Appearance.setValue("notifications", "doNotDisturb", true);
        const preset = (data.barPresets || {
        })[BarStyle.focusBar];
        if (BarStyle.focusBar !== "" && preset) {
            focus.barBefore = JSON.parse(JSON.stringify(data.bar || {
            }));
            Style.Appearance.setValue("", "bar", JSON.parse(JSON.stringify(preset)));
        }
        focus.active = true;
    }

    // finished = the time ran out (sends a notification).
    function stop(finished) {
        if (!focus.active)
            return ;

        focus.active = false;
        if (!focus.dndBefore)
            Style.Appearance.setValue("notifications", "doNotDisturb", false);

        if (focus.barBefore !== null) {
            Style.Appearance.setValue("", "bar", focus.barBefore);
            focus.barBefore = null;
        }
        if (finished === true)
            Quickshell.execDetached(["notify-send", "-a", "Quickshell", "-h", "string:x-quickshell-glyph:\u{F04FE}", "Focus done", Math.round(focus.total / 60) + " min. Take a break."]);

    }

    function toggle() {
        if (focus.active)
            focus.stop(false);
        else
            focus.start();
    }

    Timer {
        interval: 1000
        running: focus.active
        repeat: true
        onTriggered: {
            focus.remaining = Math.max(0, Math.round((focus.endsAt - Date.now()) / 1000));
            if (focus.remaining === 0)
                focus.stop(true);

        }
    }

}
