import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * worldclock/Module.qml
 * ------------------------------------------------------------
 * worldclock: the time in another city.
 *   left click   the next city
 *   right click  World clocks settings (add, rename, move, remove)
 *   hover        card with every city and how far ahead or behind it is
 * Updated once a minute.
 * Variants (edit mode): City + time (NYC 14:42), Time only.
 *
 * HOW TO MODIFY:
 *   The cities: right click, or Control Menu › Style › Bar › Plugin
 *   settings › World clocks (add, rename, move, remove). Saved as
 *     "worldClocks": [["NYC", "America/New_York"], ["TYO", "Asia/Tokyo"]]
 *   in state/bar.json.
 *
 * Category: Time and weather (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "purple"
    readonly property var cities: BarStyle.worldClocks
    // Which city the bar shows (click changes it).
    property int shown: 0
    // Per city: {time: "14:42", day: "Tue", offset: "-0500"}.
    property var times: []
    readonly property var current: root.times[Math.min(root.shown, root.times.length - 1)] ?? null
    readonly property var city: root.cities[Math.min(root.shown, root.cities.length - 1)]

    // "-0500" against our "+0100" -> "-6 h".
    function difference(offset) {
        const minutes = (o) => {
            const sign = o.startsWith("-") ? -1 : 1;
            return sign * (parseInt(o.slice(1, 3)) * 60 + parseInt(o.slice(3, 5)));
        };
        const local = -new Date().getTimezoneOffset();
        const diff = (minutes(offset) - local) / 60;
        return diff === 0 ? "same time" : (diff > 0 ? "+" : "") + diff + " h";
    }

    variants: ["city", "time"]
    variantLabels: ({
        "city": "City + time",
        "time": "Time only"
    })
    icon: "\u{F01E7}"
    textIcon: "wld"
    label: root.current ? (root.variant === "city" ? root.city[0] + " " : "") + root.current.time : ""
    clickable: true
    settingsRoute: "style.bar.plugin-settings.world-clocks"
    // Right click opens the settings.
    menuRoute: settingsRoute
    menuButton: Qt.RightButton
    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton)
            root.shown = (root.shown + 1) % root.cities.length;

    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
        onDateChanged: reader.running = true
    }

    // One line per city: "14:42 Tue -0500".
    Process {
        id: reader

        running: true
        command: ["sh", "-c", "for z in \"$@\"; do TZ=\"$z\" date '+%H:%M %a %z'; done", "sh"].concat(root.cities.map((c) => {
            return c[1];
        }))

        stdout: StdioCollector {
            onStreamFinished: {
                root.times = text.trim().split("\n").map((line) => {
                    const parts = line.split(" ");
                    return {
                        "time": parts[0] ?? "",
                        "day": parts[1] ?? "",
                        "offset": parts[2] ?? "+0000"
                    };
                });
            }
        }

    }

    popout: Component {
        Column {
            spacing: 2

            Repeater {
                model: root.cities.length

                delegate: PopoutRow {
                    required property int index
                    readonly property var t: root.times[index] ?? null

                    name: root.cities[index][0] + "  ·  " + root.cities[index][1].split("/").pop().replace(/_/g, " ")
                    value: t ? t.day + " " + t.time + "  (" + root.difference(t.offset) + ")" : ""
                    valueColor: index === root.shown ? BarColors.accent : BarColors.foreground
                }

            }

        }

    }

}
