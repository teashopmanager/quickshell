import QtQuick
import Quickshell
import "../.."
import "../../components"

/**
 * date/Module.qml
 * ------------------------------------------------------------
 * Today's date, e.g. "mån 9 nov". Click to show the year as well.
 *
 * Category: Time and weather (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "purple"
    property bool long: false

    icon: "\uf073"            // calendar glyph (Nerd Font)
    // Short word instead of the icon in text styles (Terminal).
    textIcon: "date"
    label: Qt.formatDate(clock.date, root.long ? "ddd d MMM yyyy" : "ddd d MMM")
    alwaysLabel: true
    clickable: true
    onClicked: root.long = !root.long

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
