import QtQuick
import Quickshell
import Quickshell.Wayland

// Turns the screens off after `timeout` seconds without input,
// and back on at the next key press or mouse movement.
Scope {
    id: root

    property bool active: true
    property real timeout: 300

    // Both hyprctl spellings are sent: the old one works in the greeter's
    // Hyprland (.conf), the Lua one in your normal session.
    function dpms(on) {
        const legacy = on ? "on" : "off";
        const lua = on ? "enable" : "disable";
        Quickshell.execDetached(["sh", "-c", `hyprctl dispatch dpms ${legacy} >/dev/null 2>&1; ` + `hyprctl dispatch 'hl.dsp.dpms({ action = "${lua}" })' >/dev/null 2>&1`]);
    }

    IdleMonitor {
        id: monitor

        enabled: root.active
        timeout: root.timeout
        respectInhibitors: true
        onIsIdleChanged: root.dpms(!isIdle)
    }

}
