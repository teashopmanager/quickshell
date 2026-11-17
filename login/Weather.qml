/**
 * Weather.qml
 * ------------------------------------------------------------
 * The weather for the login styles that show it (Profile, Sky): the place,
 * the weather now and the next days, from open-meteo.com.
 *
 * RESPONSIBILITY:
 * - Finds the place: greeter.json "weather" in the greeter (scripts/sync-greeter.sh
 *   copies it from state/weather.json), state/weather.json on the lock screen.
 * - Fetches the weather at start and every half hour while active.
 * - kind(code) sorts a weather code into clear, cloudy, fog, rain, snow, storm;
 *   glyph(code) gives its Nerd Font icon, describe(code) a short word for it.
 *
 * HOW TO MODIFY:
 * - MORE OR FEWER DAYS: days.
 * - CHANGE A GLYPH: glyph() below.
 *
 * NOTE:
 * - known is false until the weather has arrived (no place, no network).
 * - The greeter runs as another user, so it can't read your files; that is
 *   why the place is copied into greeter.json.
 */

import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var ctl: null
    property bool lock: false
    property bool active: true
    property int days: 3
    property var lockPlace: null
    readonly property var place: root.ctl?.config?.weather?.place ?? root.lockPlace
    property bool known: false
    property int currentTemp: 0
    property int currentCode: 0
    property bool isDay: true
    // [{ day: "Tue", high: 4, code: 3 }], tomorrow first.
    property var forecast: []

    // "clear", "cloudy", "fog", "rain", "snow" or "storm".
    function kind(value) {
        if (value <= 1)
            return "clear";

        if (value <= 3)
            return "cloudy";

        if (value === 45 || value === 48)
            return "fog";

        if ((value >= 71 && value <= 77) || value === 85 || value === 86)
            return "snow";

        if (value >= 95)
            return "storm";

        return "rain";
    }

    function glyph(value) {
        switch (root.kind(value)) {
        case "clear":
            return "";
        case "cloudy":
            return "";
        case "fog":
            return "";
        case "snow":
            return "";
        case "storm":
            return "";
        default:
            return "";
        }
    }

    // A short word for the weather, e.g. "rain".
    function describe(value) {
        switch (root.kind(value)) {
        case "clear":
            return root.isDay ? "sunny" : "clear";
        case "cloudy":
            return value === 3 ? "overcast" : "cloudy";
        default:
            return root.kind(value);
        }
    }

    function fetch() {
        if (!root.active || !root.place || root.place.lat === undefined || root.place.lon === undefined || request.running)
            return ;

        request.command = ["curl", "-sf", "--max-time", "8", "https://api.open-meteo.com/v1/forecast?latitude=" + root.place.lat + "&longitude=" + root.place.lon + "&current=temperature_2m,weather_code,is_day&daily=temperature_2m_max,weather_code&timezone=auto&forecast_days=" + (root.days + 1)];
        request.running = true;
    }

    function read(text) {
        try {
            const data = JSON.parse(text);
            root.currentTemp = Math.round(data.current.temperature_2m);
            root.currentCode = data.current.weather_code;
            root.isDay = data.current.is_day === 1;
            const list = [];
            for (let i = 1; i < data.daily.time.length; i++) {
                list.push({
                    "day": Qt.formatDate(new Date(data.daily.time[i] + "T12:00:00"), "ddd"),
                    "high": Math.round(data.daily.temperature_2m_max[i]),
                    "code": data.daily.weather_code[i]
                });
            }
            root.forecast = list;
            root.known = true;
        } catch (error) {
            root.known = false;
        }
    }

    onPlaceChanged: root.fetch()
    onActiveChanged: root.fetch()
    Component.onCompleted: root.fetch()

    // The lock screen runs as you, so it reads your weather place directly.
    FileView {
        path: root.lock ? Quickshell.env("HOME") + "/.config/quickshell/state/weather.json" : ""
        printErrors: false
        onLoaded: {
            try {
                root.lockPlace = JSON.parse(text()).place ?? null;
            } catch (error) {
                root.lockPlace = null;
            }
        }
    }

    Process {
        id: request

        stdout: StdioCollector {
            id: answer

            onStreamFinished: root.read(answer.text)
        }

    }

    Timer {
        interval: 30 * 60 * 1000
        repeat: true
        running: root.active
        onTriggered: root.fetch()
    }

}
