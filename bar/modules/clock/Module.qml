import QtQuick
import Quickshell
import "../.."
import "../../components"
/**
 * clock/Module.qml
 * ------------------------------------------------------------
 * The time (12:34). Its look follows "clock" in the style:
 *   plain      normal text
 *   fill       the clock's group is filled with the accent color
 *              (dark text there comes from the group, see BarGroup)
 *   text       accent-colored, bold text
 *   underline  normal text with an accent line under it
 * 24/12-hour and seconds: Control Menu › Setup › System › Date & Time
 * ("bar": { "clock24", "clockSeconds" } in state/appearance.json).
 *
 * The smallest module: copy this file to start a new one.
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "accent"
    // e.g. "HH:mm", "h:mm AP", "HH:mm:ss"; one part per line in a vertical bar.
    readonly property string format: {
        const hours = BarStyle.clock24 ? "HH" : "hh";
        const seconds = BarStyle.clockSeconds;
        if (BarStyle.vertical)
            return hours + "\nmm" + (seconds ? "\nss" : "") + (BarStyle.clock24 ? "" : "\nAP");

        return (BarStyle.clock24 ? "HH:mm" : "h:mm") + (seconds ? ":ss" : "") + (BarStyle.clock24 ? "" : " AP");
    }

    label: Qt.formatDateTime(clock.date, root.format)
    alwaysLabel: true
    bold: BarStyle.clockStyle === "text"
    labelColor: BarStyle.clockStyle === "text" ? BarColors.accent : BarColors.foreground

    SystemClock {
        id: clock
        precision: BarStyle.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    // "underline": an accent line under the time.
    Rectangle {
        visible: BarStyle.clockStyle === "underline"
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - BarStyle.modulePadding * 2
        height: 2
        radius: 1
        color: BarColors.accent
    }
}
