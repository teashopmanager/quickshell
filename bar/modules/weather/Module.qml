import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
import "../../../appearance" as Style
/**
 * weather/Module.qml
 * ------------------------------------------------------------
 * Current weather and temperature, e.g. "4°C" with a cloud icon.
 * The temperature is shown in every bar mode, compact too.
 *   left click    switch between °C and °F (remembered in state/bar.json)
 *   middle click  update now
 *   right click   3-day forecast, hour by hour, in a terminal (forecast.py)
 * The label shows "…" while it updates.
 *
 * HOW TO MODIFY:
 * - CHANGE THE PLACE: Setup › System › Location (saved as "place"
 *   in state/weather.json; none = your location from your IP address).
 * - CHANGE THE TERMINAL: set terminal if you don't use kitty.
 *
 * NOTE:
 * - Weather from MET Norway (yr.no) through yr.py next to this file. Set
 *   CONTACT in yr.py once (MET Norway requires it). yr.py caches the
 *   forecast and only asks yr.no again when it has expired, so the
 *   interval here costs them nothing extra.
 * - Errors (no CONTACT, unknown city) show once as a notification; no
 *   network just keeps the last value.
 *
 * Category: Time and weather (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "sky"
    // Chosen in Setup › System › Location: {name, detail, lat, lon}, or none for the IP location.
    readonly property var location: Style.Appearance.data.weather?.place ?? null
    readonly property string where: root.location ? root.location.lat + "," + root.location.lon : ""
    readonly property string whereName: root.location?.name ?? ""
    readonly property string terminal: "kitty"
    readonly property int intervalMinutes: 30
    property real celsius: 0
    readonly property int fahrenheit: Math.round(root.celsius * 9 / 5 + 32)
    // Saved as "weatherFahrenheit" in state/bar.json.
    readonly property bool useFahrenheit: BarStyle.settings.weatherFahrenheit === true
    property bool hasData: false
    property string glyph: "\u{F0590}"
    property string condition: ""
    property string place: ""
    property bool night: false
    // Last error shown, so the same one doesn't notify every 30 minutes.
    property string lastError: ""

    readonly property string yrScript: Qt.resolvedUrl("yr.py").toString().replace("file://", "")
    readonly property string forecastScript: Qt.resolvedUrl("forecast.py").toString().replace("file://", "")

    visible: root.hasData
    icon: root.glyph
    textIcon: "wx"
    label: fetch.running ? "…" : (root.useFahrenheit ? root.fahrenheit + "°F" : Math.round(root.celsius) + "°C")
    alwaysLabel: true
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.RightButton)
            Quickshell.execDetached([root.terminal, "--class", "weather-forecast", "--title", "Weather", "-e", "bash", "-c", "python3 \"$1\" \"$2\" \"$3\" \"$4\"; read -rsn1 -p '  Press any key to close' _", "bash", root.forecastScript, root.where, root.useFahrenheit ? "f" : "c", root.whereName]);
        else if (mouse.button === Qt.MiddleButton) {
            if (!fetch.running)
                fetch.running = true;
        } else
            Style.Appearance.setValue("bar", "weatherFahrenheit", !root.useFahrenheit);
    }

    // Asks yr.py for the current weather as one JSON line.
    Process {
        id: fetch

        command: ["python3", root.yrScript, root.where, root.whereName]

        stdout: StdioCollector {
            onStreamFinished: {
                let data;
                try {
                    data = JSON.parse(text);
                } catch (error) {
                    return ;
                }
                if (data.error) {
                    // "no connection" is normal on a laptop; the rest needs fixing.
                    if (!data.error.startsWith("no connection") && data.error !== root.lastError)
                        Quickshell.execDetached(["notify-send", "-a", "Weather", "Weather", data.error]);

                    root.lastError = data.error;
                    return ;
                }
                root.lastError = "";
                root.celsius = Number(data.celsius);
                root.glyph = data.icon;
                root.condition = data.condition ?? "";
                root.place = data.place ?? "";
                root.night = data.night === true;
                root.hasData = true;
            }
        }
    }

    // A new place in Setup › System › Location: update right away.
    onWhereChanged: {
        if (fetch.running)
            refetch.start();
        else
            fetch.running = true;
    }

    // Waits for a running update to finish before asking again for the new place.
    Timer {
        id: refetch

        interval: 500
        repeat: true
        onTriggered: {
            if (!fetch.running) {
                stop();
                fetch.running = true;
            }
        }
    }

    Timer {
        interval: root.intervalMinutes * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!fetch.running)
                fetch.running = true;

        }
    }

    // Place, condition and temperature; right click for the forecast.
    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                visible: root.place !== ""
                name: "Place"
                value: root.place
            }

            PopoutRow {
                visible: root.condition !== ""
                name: "Now"
                value: root.condition
            }

            PopoutRow {
                name: "Temperature"
                value: root.hasData ? root.label : "no data yet"
            }

            PopoutRow {
                name: "Right click"
                value: "3-day forecast"
                valueColor: BarColors.muted
            }

        }

    }

}
