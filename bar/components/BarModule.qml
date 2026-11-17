/**
 * BarModule.qml
 * ------------------------------------------------------------
 * The building block for modules: an icon, a text, click and scroll.
 * Every module in modules/ (except Workspaces) starts from this:
 *     BarModule {
 *         icon: ""        // a Nerd Font glyph
 *         label: "12:00"
 *         clickable: true
 *         onClicked: mouse => console.log("clicked")
 *     }
 * Spacing, fonts, hover and dividers follow the chosen style.
 * In a left/right bar the label goes under the icon (or is hidden
 * with "compact": true), so keep labels short.
 */

import ".."
import QtQuick
import Quickshell

// SCROLLING LABEL: set maxLabelWidth (px). A longer label then moves
// like a band ("text · text"), pauses scrollPause ms at the start of
// every round and stops under the mouse. Only in a horizontal bar.
//     BarModule { label: "a long song title"; maxLabelWidth: 180 }
// scrollLabel: false cuts it with "…" instead. The bar may also set
// room (the title in the center): the label then never gets wider
// than the space between the left and right sides.
//
// MENU ON CLICK: set menuRoute to open a Control Menu route, e.g.
//     BarModule { menuRoute: "setup.bluetooth" }                  left click
//     BarModule { menuRoute: "setup.audio"; menuButton: Qt.RightButton }
// The other buttons still reach onClicked (e.g. mute on left click).
Item {
    id: root

    // ============================================================
    // CONTENT
    // ============================================================
    property string icon: ""
    // Nerd Font glyph, "" for none
    property string label: ""
    // text after (or under) the icon, "" for none
    // Short word used instead of the icon in Terminal. Each module
    // sets its own, e.g. textIcon: "vol".
    property string textIcon: ""
    // ============================================================
    // LOOK
    // ============================================================
    property color iconColor: BarColors.iconColor
    property color labelColor: BarColors.foreground
    property bool bold: false
    // Keep the text in styles with "labels: false" (clock, recording).
    property bool alwaysLabel: false
    // Widest the label may be in px; a longer label scrolls like a band.
    // 0 = no limit (the label is as wide as its text).
    property int maxLabelWidth: 0
    // Scrolling speed in px per second.
    property real scrollSpeed: 30
    // ms the label stands still at the start of each round.
    property int scrollPause: 2000
    // Stops scrolling while the mouse is over the module.
    property bool scrollPauseOnHover: true
    // Text between the two copies of a scrolling label.
    property string scrollGap: " · "
    // false = a label that does not fit is cut with "…" instead of scrolling.
    property bool scrollLabel: true
    // Space the whole module may use, set by the bar (the title in the
    // center gets the space between the left and right sides). 0 = no limit.
    property int room: 0
    // false = ignore room, the label is as wide as its text (or maxLabelWidth).
    property bool useRoom: true
    // Dark icon and text, set by BarGroup when the color behind the
    // module (a colored group, or the wallpaper) makes them easier to read.
    property bool onColor: false
    // ============================================================
    // INPUT
    // ============================================================
    property bool clickable: false
    // Control Menu route opened by a click, e.g. "setup.bluetooth" ("" = none).
    // Labels in lowercase, spaces as "-", levels joined by dots.
    property string menuRoute: ""
    // The button that opens menuRoute; every other click goes to onClicked.
    property int menuButton: Qt.LeftButton
    readonly property bool vertical: BarStyle.vertical
    readonly property bool showLabel: label !== "" && (BarStyle.showLabels || alwaysLabel)
    readonly property bool useTextIcon: BarStyle.textIcons && textIcon !== ""

    // hover highlight and a hand cursor
    // mouse.button: Qt.LeftButton, Qt.RightButton, ...
    signal clicked(var mouse)
    // delta > 0: scroll up
    signal scrolled(int delta)

    implicitWidth: vertical ? BarStyle.moduleHeight : content.implicitWidth + BarStyle.modulePadding * 2
    implicitHeight: vertical ? content.implicitHeight + BarStyle.modulePadding * 2 : BarStyle.moduleHeight

    // Opens the Control Menu at menuRoute.
    function openMenu() {
        Quickshell.execDetached(["qs", "ipc", "-p", Quickshell.env("HOME") + "/.config/quickshell", "call", "controlmenu", "openAt", root.menuRoute]);
    }

    // Hover highlight.
    Rectangle {
        anchors.fill: parent
        radius: BarStyle.radius
        color: root.clickable && mouseArea.containsMouse ? (root.onColor ? BarColors.hoverOnColor : BarColors.hover) : "transparent"
    }

    // Divider before the module (separators), except first in the group.
    Rectangle {
        visible: BarStyle.separators && (root.vertical ? root.y : root.x) > 0
        color: BarColors.border
        width: root.vertical ? Math.round(parent.width * 0.5) : 1
        height: root.vertical ? 1 : Math.round(parent.height * 0.5)
        x: root.vertical ? Math.round((parent.width - width) / 2) : 0
        y: root.vertical ? 0 : Math.round((parent.height - height) / 2)
    }

    // Icon and label: side by side, or the label under the icon.
    Grid {
        id: content

        anchors.centerIn: parent
        rows: root.vertical ? -1 : 1
        columns: root.vertical ? 1 : -1
        spacing: root.vertical ? 1 : BarStyle.iconSpacing
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        // Icon, or its short word in Terminal.
        Text {
            id: iconText

            visible: root.icon !== ""
            text: root.useTextIcon ? root.textIcon : root.icon
            color: root.onColor ? BarColors.onAccent : root.useTextIcon ? BarColors.muted : root.iconColor
            font.family: root.useTextIcon ? BarStyle.font : BarStyle.iconFont
            font.pixelSize: root.useTextIcon ? BarStyle.labelSize : BarStyle.iconSize
        }

        // Label. With maxLabelWidth set and a longer text, it scrolls
        // like a band: "text  ·  text" moving left, in a loop.
        Item {
            id: labelBox

            // Never wider than the bar in a vertical bar.
            readonly property int maxWidth: root.vertical ? BarStyle.moduleHeight - 2 : 100000
            // Space left for the label inside room (minus padding and icon).
            readonly property int roomForLabel: root.useRoom && root.room > 0 ? Math.max(1, root.room - BarStyle.modulePadding * 2 - (iconText.visible ? iconText.implicitWidth + BarStyle.iconSpacing : 0)) : 0
            // The tightest of maxLabelWidth and room, 0 = no limit.
            readonly property int fit: root.vertical ? 0 : root.maxLabelWidth > 0 && roomForLabel > 0 ? Math.min(root.maxLabelWidth, roomForLabel) : Math.max(root.maxLabelWidth, roomForLabel)
            // Scrolls only in a horizontal bar, when the text does not fit.
            readonly property bool scrolls: root.scrollLabel && fit > 0 && labelText.implicitWidth > fit
            readonly property int limit: fit > 0 ? fit : maxWidth
            // How far the band moves before it starts over.
            readonly property real distance: labelText.implicitWidth + gap.implicitWidth

            visible: root.showLabel
            width: Math.min(labelText.implicitWidth, limit)
            height: labelText.implicitHeight
            clip: scrolls
            onScrollsChanged: band.x = 0

            Row {
                id: band

                Text {
                    id: labelText

                    text: root.label
                    color: root.onColor ? BarColors.onAccent : root.labelColor
                    font.family: BarStyle.font
                    font.pixelSize: BarStyle.labelSize
                    font.bold: root.bold
                    horizontalAlignment: Text.AlignHCenter
                    width: labelBox.scrolls ? implicitWidth : labelBox.width
                    elide: labelBox.scrolls ? Text.ElideNone : Text.ElideRight
                }

                // Gap and the second copy, only while scrolling.
                Text {
                    id: gap

                    visible: labelBox.scrolls
                    text: root.scrollGap
                    color: root.onColor ? BarColors.onAccent : BarColors.muted
                    font.family: BarStyle.font
                    font.pixelSize: BarStyle.labelSize
                }

                Text {
                    visible: labelBox.scrolls
                    text: root.label
                    color: labelText.color
                    font: labelText.font
                }

            }

            // Pause at the start, then move one full text length, again and again.
            SequentialAnimation {
                id: scrollAnimation

                running: labelBox.scrolls && root.visible
                paused: running && root.scrollPauseOnHover && mouseArea.containsMouse
                loops: Animation.Infinite

                PropertyAction {
                    target: band
                    property: "x"
                    value: 0
                }

                PauseAnimation {
                    duration: root.scrollPause
                }

                NumberAnimation {
                    target: band
                    property: "x"
                    from: 0
                    to: -labelBox.distance
                    duration: Math.max(1, labelBox.distance / Math.max(1, root.scrollSpeed) * 1000)
                }

            }

            // Starts from the beginning when the text changes (a new song).
            Connections {
                function onLabelChanged() {
                    band.x = 0;
                    if (scrollAnimation.running)
                        scrollAnimation.restart();

                }

                target: root
            }

        }

    }

    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: (mouse) => {
            if (root.menuRoute !== "" && mouse.button === root.menuButton)
                root.openMenu();
            else
                root.clicked(mouse);
        }
        onWheel: (wheel) => {
            return root.scrolled(wheel.angleDelta.y);
        }
    }

}
