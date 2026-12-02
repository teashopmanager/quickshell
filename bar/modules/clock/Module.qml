import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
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
 * ("clock24", "clockSeconds" in state/bar.json).
 *
 * In every look except "plain" it has a clock icon.
 * Variants (edit mode): Digital, Stacked, Words ("sju över åtta"),
 * Analog, Binary, Date + time. Drawn ones are files in variants/.
 *   hover  the date slides out, and a calendar with week numbers opens
 *          (‹ › change month, click the month name to go back to today)
 *
 * The smallest module: copy this file to start a new one (without
 * the calendar).
 *
 * Category: Time and weather (groups it in edit mode's Add plugin list)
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

    // The time, also read by the drawn variants (variants/*.qml).
    readonly property date now: clock.date

    // Swedish words for 1-20 (15 is "kvart"), and the hours 1-12.
    readonly property var numberWords: ["", "ett", "två", "tre", "fyra", "fem", "sex", "sju", "åtta", "nio", "tio", "elva", "tolv", "tretton", "fjorton", "kvart", "sexton", "sjutton", "arton", "nitton", "tjugo"]
    readonly property var hourWords: ["tolv", "ett", "två", "tre", "fyra", "fem", "sex", "sju", "åtta", "nio", "tio", "elva"]

    // 20:07 -> "sju över åtta", 20:25 -> "fem i halv nio", 20:45 -> "kvart i nio".
    function words(date) {
        const m = date.getMinutes();
        const hour = (h) => {
            return root.hourWords[h % 12];
        };
        const h = date.getHours();
        if (m === 0)
            return "prick " + hour(h);

        if (m <= 20)
            return root.numberWords[m] + " över " + hour(h);

        if (m < 30)
            return root.numberWords[30 - m] + " i halv " + hour(h + 1);

        if (m === 30)
            return "halv " + hour(h + 1);

        if (m < 40)
            return root.numberWords[m - 30] + " över halv " + hour(h + 1);

        return root.numberWords[60 - m] + " i " + hour(h + 1);
    }

    // digital: 20:07 · stacked: 20 over 07 · words: "sju över åtta" ·
    // analog: a small clock face · binary: the digits as dots ·
    // datetime: "tis 1 dec  20:07". Drawn ones are files in variants/.
    variants: ["digital", "stacked", "words", "analog", "binary", "datetime"]
    variantLabels: ({
        "datetime": "Date + time"
    })
    readonly property bool drawn: ["stacked", "analog", "binary"].includes(root.variant)
    customSource: root.drawn ? Qt.resolvedUrl("variants/" + root.variant.charAt(0).toUpperCase() + root.variant.slice(1) + ".qml") : ""
    label: root.variant === "words" ? root.words(clock.date) : root.variant === "datetime" ? clock.date.toLocaleDateString(Qt.locale(), "ddd d MMM") + "  " + Qt.formatDateTime(clock.date, root.format) : root.drawn ? "" : Qt.formatDateTime(clock.date, root.format)
    icon: root.look === "plain" || root.drawn ? "" : "\u{F0150}"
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

    // The date on hover, e.g. "tis 1 dec".
    expand: Component {
        Text {
            leftPadding: BarStyle.iconSpacing
            text: clock.date.toLocaleDateString(Qt.locale(), "ddd d MMM")
            color: BarColors.muted
            font.family: BarStyle.font
            font.pixelSize: BarStyle.labelSize
        }

    }

    // Month calendar with week numbers.
    popout: Component {
        ColumnLayout {
            id: calendar

            // The month shown; starts at today's.
            property int month: clock.date.getMonth()
            property int year: clock.date.getFullYear()

            function step(delta) {
                const d = new Date(calendar.year, calendar.month + delta, 1);
                calendar.month = d.getMonth();
                calendar.year = d.getFullYear();
            }

            spacing: 6

            // ‹ month year ›
            RowLayout {
                Layout.fillWidth: true

                BarIconButton {
                    icon: "\u{F0141}"
                    onClicked: calendar.step(-1)
                }

                Text {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: new Date(calendar.year, calendar.month, 1).toLocaleDateString(Qt.locale(), "MMMM yyyy")
                    color: BarColors.foreground
                    font.family: BarStyle.font
                    font.pixelSize: BarStyle.fontSize + 1
                    font.bold: true

                    // Back to this month.
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            calendar.month = clock.date.getMonth();
                            calendar.year = clock.date.getFullYear();
                        }
                    }

                }

                BarIconButton {
                    icon: "\u{F0142}"
                    onClicked: calendar.step(1)
                }

            }

            GridLayout {
                columns: 2
                columnSpacing: 4
                rowSpacing: 2

                Item {
                    implicitWidth: 1
                    implicitHeight: 1
                }

                DayOfWeekRow {
                    Layout.fillWidth: true
                    locale: grid.locale

                    delegate: Text {
                        required property string shortName

                        text: shortName
                        horizontalAlignment: Text.AlignHCenter
                        color: BarColors.muted
                        font.family: BarStyle.font
                        font.pixelSize: BarStyle.fontSize - 2
                    }

                }

                WeekNumberColumn {
                    Layout.fillHeight: true
                    month: grid.month
                    year: grid.year
                    locale: grid.locale

                    delegate: Text {
                        required property int weekNumber

                        text: weekNumber
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        color: root.tintColor
                        font.family: BarStyle.font
                        font.pixelSize: BarStyle.fontSize - 2
                    }

                }

                MonthGrid {
                    id: grid

                    month: calendar.month
                    year: calendar.year
                    locale: Qt.locale()
                    spacing: 2

                    delegate: Rectangle {
                        required property var model
                        readonly property bool today: model.today

                        implicitWidth: 28
                        implicitHeight: 24
                        radius: 6
                        color: today ? root.tintColor : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: parent.model.day
                            color: parent.today ? BarColors.onAccent : parent.model.month === grid.month ? BarColors.foreground : BarColors.muted
                            opacity: parent.model.month === grid.month ? 1 : 0.5
                            font.family: BarStyle.font
                            font.pixelSize: BarStyle.fontSize
                            font.bold: parent.today
                        }

                    }

                }

            }

        }

    }

}
