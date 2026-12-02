import QtQuick
import Quickshell
import "../../../appearance"
import "../.."
import "../../components"
/**
 * sun/Module.qml
 * ------------------------------------------------------------
 * sun: the next sunrise or sunset where you are.
 *   hover  card with sunrise, sunset, day length and the moon's phase
 * Worked out here from your location (no internet), once a minute.
 * Variants (edit mode): Next (sunrise / sunset), Moon (the moon's phase).
 *
 * HOW TO MODIFY:
 *   The location: Control Menu › Style › Bar › Plugin settings › Sun
 *   location (your own, "sunLat" / "sunLon" in state/bar.json), else the one in
 *   Setup › Location (weather), else Stockholm.
 *
 * NOTE: the sun math is NOAA's solar calculator, right within a minute.
 * Above the polar circle there may be no sunrise or sunset ("—").
 *
 * Category: Time and weather (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Edit mode › Settings opens these (Control Menu).
    settingsRoute: "style.bar.plugin-settings.sun-location"
    // Own color in colored looks (edit mode can change it).
    tint: "yellow"
    // Its own place (Plugin settings) > the weather location > Stockholm.
    readonly property var weatherPlace: Appearance.data?.weather?.place ?? null
    readonly property var place: BarStyle.sunPlace ?? (root.weatherPlace && root.weatherPlace.lat !== undefined ? root.weatherPlace : null)
    readonly property real lat: root.place ? Number(root.place.lat) : 59.33
    readonly property real lon: root.place ? Number(root.place.lon) : 18.07
    readonly property date now: clock.date
    // Today's and tomorrow's times (Date, or null when it doesn't happen).
    readonly property var today: root.sunTimes(root.now)
    readonly property var tomorrow: root.sunTimes(new Date(root.now.getTime() + 86400000))
    // The next event: {rise: bool, at: Date}.
    readonly property var next: {
        const t = root.now.getTime();
        if (root.today.rise && root.today.rise.getTime() > t)
            return {
            "rise": true,
            "at": root.today.rise
        };

        if (root.today.set && root.today.set.getTime() > t)
            return {
            "rise": false,
            "at": root.today.set
        };

        return {
            "rise": true,
            "at": root.tomorrow.rise
        };
    }
    readonly property var moonNames: ["New moon", "Waxing crescent", "First quarter", "Waxing gibbous", "Full moon", "Waning gibbous", "Last quarter", "Waning crescent"]
    readonly property var moonIcons: ["\u{F0F64}", "\u{F0F67}", "\u{F0F61}", "\u{F0F68}", "\u{F0F62}", "\u{F0F66}", "\u{F0F63}", "\u{F0F65}"]
    // 0-7, from a known new moon (2000-01-06 18:14 UTC) and the 29.53 day cycle.
    readonly property int moonPhase: {
        const days = (root.now.getTime() - Date.UTC(2000, 0, 6, 18, 14)) / 86400000;
        const age = ((days % 29.530588) + 29.530588) % 29.530588;
        return Math.floor(age / 29.530588 * 8 + 0.5) % 8;
    }

    // Sunrise and sunset on the day of date: {rise, set} as Dates (null
    // when the sun doesn't rise or set). NOAA's solar calculator.
    function sunTimes(date) {
        const rad = Math.PI / 180;
        const midnight = Date.UTC(date.getFullYear(), date.getMonth(), date.getDate());
        // Julian centuries since J2000, at noon of that day.
        const t = ((midnight + 43200000) / 86400000 + 2440587.5 - 2451545) / 36525;
        const l0 = (280.46646 + t * (36000.76983 + t * 0.0003032)) % 360;
        const m = 357.52911 + t * (35999.05029 - 0.0001537 * t);
        const e = 0.016708634 - t * (0.000042037 + 1.267e-07 * t);
        const c = Math.sin(m * rad) * (1.914602 - t * (0.004817 + 1.4e-05 * t)) + Math.sin(2 * m * rad) * (0.019993 - 0.000101 * t) + Math.sin(3 * m * rad) * 0.000289;
        const omega = 125.04 - 1934.136 * t;
        const appLong = l0 + c - 0.00569 - 0.00478 * Math.sin(omega * rad);
        const obliq = 23 + (26 + (21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))) / 60) / 60 + 0.00256 * Math.cos(omega * rad);
        const decl = Math.asin(Math.sin(obliq * rad) * Math.sin(appLong * rad));
        const y = Math.pow(Math.tan(obliq * rad / 2), 2);
        const eqTime = 4 / rad * (y * Math.sin(2 * l0 * rad) - 2 * e * Math.sin(m * rad) + 4 * e * y * Math.sin(m * rad) * Math.cos(2 * l0 * rad) - 0.5 * y * y * Math.sin(4 * l0 * rad) - 1.25 * e * e * Math.sin(2 * m * rad));
        const cosHa = Math.cos(90.833 * rad) / (Math.cos(root.lat * rad) * Math.cos(decl)) - Math.tan(root.lat * rad) * Math.tan(decl);
        if (cosHa > 1 || cosHa < -1)
            return {
            "rise": null,
            "set": null
        };

        const ha = Math.acos(cosHa) / rad;
        // Solar noon in minutes after UTC midnight.
        const noon = 720 - 4 * root.lon - eqTime;
        return {
            "rise": new Date(midnight + (noon - 4 * ha) * 60000),
            "set": new Date(midnight + (noon + 4 * ha) * 60000)
        };
    }

    function hhmm(date) {
        return date ? Qt.formatTime(date, "HH:mm") : "—";
    }

    variants: ["next", "moon"]
    icon: root.variant === "moon" ? root.moonIcons[root.moonPhase] : root.next.rise ? "\u{F059C}" : "\u{F059B}"
    textIcon: "sun"
    label: root.variant === "moon" ? "" : root.hhmm(root.next.at)

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "Sunrise"
                value: root.hhmm(root.today.rise)
            }

            PopoutRow {
                name: "Sunset"
                value: root.hhmm(root.today.set)
            }

            PopoutRow {
                name: "Daylight"
                value: root.today.rise && root.today.set ? Math.floor((root.today.set - root.today.rise) / 3600000) + " h " + Math.round((root.today.set - root.today.rise) % 3600000 / 60000) + " min" : "—"
            }

            PopoutRow {
                name: "Moon"
                value: root.moonNames[root.moonPhase]
            }

        }

    }

}
