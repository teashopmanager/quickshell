/**
 * BarModule.qml
 * ------------------------------------------------------------
 * The building block for modules: an icon, a text, click and scroll.
 * Every module in modules/ (except Workspaces and Tray) starts from this:
 *     BarModule {
 *         icon: ""        // a Nerd Font glyph
 *         label: "12:00"
 *         tint: "green"    // the module's own color in colored looks
 *         clickable: true
 *         onClicked: mouse => console.log("clicked")
 *     }
 * Spacing, fonts, hover and dividers follow the chosen style.
 * In a left/right bar the label goes under the icon (or is hidden
 * with "compact": true), so keep labels short.
 *
 * HOW TO MODIFY:
 *   ADD A LOOK:    add its name in BarStyle.moduleLooks, then draw it in
 *                  the LOOKS section below (background, chip, colors).
 *   CHANGE COLORS: iconColor is the module's color in every look. By
 *                  default it is tintColor (the color chosen in edit mode,
 *                  else the module's tint, else the accent in "plain").
 *                  A module may still set iconColor for a status (muted
 *                  = red); use tintColor for its normal color.
 *
 * NOTE: the look, color and "show" of a module are set per module in
 * edit mode and read from BarStyle.moduleValue(moduleName, ...).
 * moduleName is set by BarGroup when it creates the module.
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
//
// EXPAND ON HOVER: set expand to a Component. It slides out after the
// label while the mouse is over the module (a slider, buttons, ...).
//     BarModule { expand: Component { Text { text: "more" } } }
//
// POPOUT ON HOVER: set popout to a Component. It opens in a small card
// next to the bar after popoutDelay ms over the module, and stays open
// while the mouse is over the module or the card. PopoutRow is a ready
// "name  value" line for it.
//     BarModule { popout: Component { PopoutRow { name: "IP"; value: "10.0.0.2" } } }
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
    // The module's folder name ("volume"), set by BarGroup.
    property string moduleName: ""
    // An image instead of the glyph: an app icon, a cover ("" = the glyph).
    property string iconSource: ""
    // ============================================================
    // DISPLAY (edit mode › Display): how the value is drawn
    // ============================================================
    // The module's value from 0 to 1 (battery 64 % = 0.64), -1 = none.
    // With a value it can be drawn as a bar, ring, dots, steps or graph;
    // each one is a file in components/displays/.
    property real value: -1
    // The last values, newest last (for "graph").
    property var history: []
    readonly property int historyLength: 10
    // The display chosen in edit mode, "text" = icon and value as before.
    readonly property string display: {
        const own = BarStyle.moduleValue(moduleName, "display", "");
        return value >= 0 && BarStyle.moduleDisplays.includes(own) ? own : "text";
    }
    // Displays that replace the text, or the icon.
    readonly property bool displayHidesLabel: ["bar", "dots", "steps"].includes(display)
    readonly property bool displayHidesIcon: display === "ring"
    // ============================================================
    // VARIANTS (edit mode › Variant): the module's own ways to show itself
    // ============================================================
    // Variant names, the first is the default, e.g. ["digital", "analog"].
    // The module changes its label/icon for each; one that needs drawing
    // sets customSource to a QML file in its own folder.
    property var variants: []
    // Names shown in edit mode ({ "datetime": "Date + time" }); else the
    // name with a capital letter.
    property var variantLabels: ({
    })
    readonly property string variant: {
        const own = BarStyle.moduleValue(moduleName, "variant", "");
        return variants.includes(own) ? own : (variants.length > 0 ? variants[0] : "");
    }
    // Drawn after the icon (an analog clock face, equalizer bars). Set it
    // with Qt.resolvedUrl("variants/Analog.qml") in the module, so the
    // path is the module's own. The item gets "module" set to this module.
    property url customSource: ""
    // ============================================================
    // LOOK (per module in edit mode, else the style's "look")
    // ============================================================
    // The module's own theme color name, used by every look except
    // "plain" when no color is chosen in edit mode ("" = the accent).
    property string tint: ""
    // The look: the module's choice in edit mode, else the style's.
    readonly property string look: {
        const own = BarStyle.moduleValue(moduleName, "look", "");
        return BarStyle.moduleLooks.includes(own) ? own : BarStyle.look;
    }
    // The color chosen in edit mode ("" = none).
    readonly property string chosenColor: BarStyle.moduleValue(moduleName, "color", "")
    // The module's normal color: chosen > tint (not in "plain") > accent.
    readonly property color tintColor: chosenColor !== "" ? BarColors.named(chosenColor) : look === "plain" ? BarColors.iconColor : BarColors.named(tint)
    // "both", "icon" or "text" (edit mode). A module without an icon
    // keeps its text, and one without text keeps its icon.
    readonly property string show: BarStyle.moduleValue(moduleName, "show", "both")
    property color iconColor: tintColor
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
    // Control Menu route with this module's settings ("" = none). Edit
    // mode's inspector shows a Settings button that opens it.
    property string settingsRoute: ""
    // ============================================================
    // EXPAND AND POPOUT
    // ============================================================
    // Slides out after the label on hover (null = none).
    property Component expand: null
    // Card next to the bar on hover (null = none).
    property Component popout: null
    // ms over the module before the popout opens (Style › Bar › Behavior).
    property int popoutDelay: BarStyle.popoutDelay
    // ============================================================
    // ATTENTION
    // ============================================================
    // The icon fades in and out while true (low battery, recording).
    // Runs only while the module is visible.
    property bool pulse: false
    // What the pulse means, shown in edit mode ("when low"). "" = the
    // module never pulses, so the inspector has no switch for it.
    property string pulseLabel: ""
    // True while the popout is open.
    property bool popoutOpen: false
    // True while the mouse is over the popout card.
    property bool popoutHovered: false
    // ============================================================
    // STATE
    // ============================================================
    readonly property bool vertical: BarStyle.vertical
    readonly property bool hovered: hoverHandler.hovered
    // Card, slide-out and pulse after Style › Bar › Behavior and this
    // module's own switches in edit mode (off in either = off).
    readonly property bool popoutOn: popout !== null && BarStyle.popouts && BarStyle.moduleValue(moduleName, "popout", true) !== false
    readonly property bool expandOn: expand !== null && BarStyle.expands && BarStyle.moduleValue(moduleName, "expand", true) !== false
    readonly property bool pulseOn: pulse && BarStyle.animate && BarStyle.moduleValue(moduleName, "pulse", true) !== false
    // Background highlight under the mouse (clickable modules only).
    readonly property bool hoverOn: clickable && BarStyle.hoverHighlight && BarStyle.moduleValue(moduleName, "hover", true) !== false
    readonly property bool hasIcon: (icon !== "" || iconSource !== "") && !(show === "text" && hasLabel) && !displayHidesIcon
    readonly property bool hasLabel: label !== "" && (BarStyle.showLabels || alwaysLabel)
    readonly property bool showLabel: hasLabel && !(show === "icon" && (icon !== "" || iconSource !== "")) && !displayHidesLabel
    readonly property bool useTextIcon: BarStyle.textIcons && textIcon !== ""
    // ============================================================
    // LOOKS: colors and shapes
    // ============================================================
    // The module's color in this look (status colors included).
    readonly property color paint: iconColor
    // Text and icons on top of a solid paint.
    readonly property color ink: BarColors.onAccent
    // Looks that paint the whole module, only the icon, or a line.
    readonly property bool paintsModule: ["pill", "solid", "outline", "split"].includes(look)
    readonly property bool hasChip: ["chip", "square", "filled"].includes(look) && hasIcon && !useTextIcon
    // "dot": a small dot in the module's color instead of the icon.
    readonly property bool iconIsDot: look === "dot" && hasIcon && !useTextIcon
    // Icon and text on a solid color use the dark ink.
    readonly property bool iconOnPaint: look === "solid" || look === "filled" || (look === "split" && showLabel)
    readonly property bool labelOnPaint: look === "solid" || (look === "split" && !hasIcon)
    readonly property color shownIconColor: iconOnPaint ? ink : onColor ? BarColors.onAccent : useTextIcon ? BarColors.muted : paint
    readonly property color shownLabelColor: labelOnPaint ? ink : onColor ? BarColors.onAccent : labelColor
    // Space between the module's background and the bar edge across.
    readonly property int bgInset: BarStyle.groupInset > 0 ? 1 : 3
    // Round chip behind the icon (chip and filled).
    readonly property int chipSize: Math.min(BarStyle.moduleHeight - 2, BarStyle.iconSize + 8)

    // hover highlight and a hand cursor
    // mouse.button: Qt.LeftButton, Qt.RightButton, ...
    signal clicked(var mouse)
    // delta > 0: scroll up
    signal scrolled(int delta)

    // Opens the Control Menu at menuRoute.
    function openMenu() {
        Quickshell.execDetached(["qs", "ipc", "-p", Quickshell.env("HOME") + "/.config/quickshell", "call", "controlmenu", "openAt", root.menuRoute]);
    }

    // The color with an alpha.
    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    // Opens or closes the popout after the mouse moved.
    function updatePopout() {
        if (!root.popoutOn || BarEditor.active) {
            openTimer.stop();
            root.popoutOpen = false;
            return ;
        }
        if (root.hovered || root.popoutHovered) {
            closeTimer.stop();
            if (!root.popoutOpen)
                openTimer.restart();

        } else {
            openTimer.stop();
            closeTimer.restart();
        }
    }

    // Extra space for the bar of the "edge" look.
    readonly property int edgeSpace: look === "edge" ? 4 : 0

    implicitWidth: vertical ? BarStyle.moduleHeight : content.implicitWidth + BarStyle.modulePadding * 2 + edgeSpace
    implicitHeight: vertical ? content.implicitHeight + BarStyle.modulePadding * 2 + edgeSpace : BarStyle.moduleHeight
    onHoveredChanged: updatePopout()
    onPopoutHoveredChanged: updatePopout()
    onPopoutOnChanged: updatePopout()
    // Keeps the last historyLength values for the "graph" display.
    onValueChanged: {
        if (value >= 0)
            history = history.concat([value]).slice(-historyLength);

    }

    // Size changes (a longer value, a look with a chip) glide instead of jump.
    Behavior on implicitWidth {
        enabled: !root.vertical && BarStyle.animate

        NumberAnimation {
            duration: BarStyle.anim(160)
            easing.type: Easing.OutCubic
        }

    }

    Behavior on implicitHeight {
        enabled: root.vertical && BarStyle.animate

        NumberAnimation {
            duration: BarStyle.anim(160)
            easing.type: Easing.OutCubic
        }

    }

    Connections {
        function onActiveChanged() {
            root.updatePopout();
        }

        target: BarEditor
    }

    HoverHandler {
        id: hoverHandler
    }

    Timer {
        id: openTimer

        interval: root.popoutDelay
        onTriggered: root.popoutOpen = true
    }

    Timer {
        id: closeTimer

        interval: 200
        onTriggered: {
            if (!root.hovered && !root.popoutHovered)
                root.popoutOpen = false;

        }
    }

    // LOOKS: the module's own background (pill, solid, outline, split).
    Rectangle {
        anchors.fill: parent
        anchors.topMargin: root.vertical ? 1 : root.bgInset
        anchors.bottomMargin: root.vertical ? 1 : root.bgInset
        anchors.leftMargin: root.vertical ? root.bgInset : 0
        anchors.rightMargin: root.vertical ? root.bgInset : 0
        visible: root.paintsModule
        radius: BarStyle.radius
        color: root.look === "solid" ? root.paint : root.look === "pill" ? root.alpha(root.paint, 0.18) : root.look === "split" ? root.alpha(root.paint, 0.14) : "transparent"
        border.width: root.look === "outline" ? 1 : 0
        border.color: root.alpha(root.paint, 0.7)

        // LOOKS: split, the solid block behind the icon.
        Rectangle {
            id: splitBlock

            readonly property real end: root.vertical ? content.y + iconBox.y + iconBox.height + 1 - parent.anchors.topMargin : content.x + iconBox.x + iconBox.width + BarStyle.iconSpacing / 2

            visible: root.look === "split" && root.hasIcon
            width: root.vertical || !root.showLabel ? parent.width : end
            height: root.vertical && root.showLabel ? end : parent.height
            radius: parent.radius
            color: root.paint

            Behavior on color {
                ColorAnimation {
                    duration: BarStyle.anim(200)
                }

            }

            // Square corners where the block meets the text.
            Rectangle {
                visible: root.showLabel
                color: parent.color
                x: root.vertical ? 0 : parent.width - width
                y: root.vertical ? parent.height - height : 0
                width: root.vertical ? parent.width : Math.min(parent.radius, parent.width)
                height: root.vertical ? Math.min(parent.radius, parent.height) : parent.height
            }

        }

        Behavior on color {
            ColorAnimation {
                duration: BarStyle.anim(200)
            }

        }

    }

    // Hover highlight.
    Rectangle {
        anchors.fill: parent
        radius: BarStyle.radius
        color: root.hoverOn && mouseArea.containsMouse ? (root.onColor || root.look === "solid" ? BarColors.hoverOnColor : BarColors.hover) : "transparent"
    }

    // LOOKS: edge, a short bar in the module's color at its start.
    Rectangle {
        visible: root.look === "edge"
        x: root.vertical ? (parent.width - width) / 2 : 1
        y: root.vertical ? 1 : (parent.height - height) / 2
        width: root.vertical ? parent.width - BarStyle.modulePadding * 2 : 3
        height: root.vertical ? 3 : parent.height - root.bgInset * 2 - 4
        radius: 1.5
        color: root.onColor ? BarColors.onAccent : root.paint
    }

    // LOOKS: underline, a line in the module's color.
    Rectangle {
        visible: root.look === "underline"
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.bgInset - 1
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - BarStyle.modulePadding * 2
        height: 2
        radius: 1
        color: root.paint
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

    // Icon, label and expand: side by side, or the label under the icon.
    Grid {
        id: content

        anchors.centerIn: parent
        anchors.horizontalCenterOffset: root.vertical ? 0 : root.edgeSpace / 2
        anchors.verticalCenterOffset: root.vertical ? root.edgeSpace / 2 : 0
        rows: root.vertical ? -1 : 1
        columns: root.vertical ? 1 : -1
        spacing: root.vertical ? 1 : BarStyle.iconSpacing
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        // Icon (on a round chip in "chip" and "filled"), or its short word in Terminal.
        Item {
            id: iconBox

            visible: root.hasIcon
            readonly property int imageSize: root.hasChip ? root.chipSize - 6 : BarStyle.iconSize + 2

            implicitWidth: root.hasChip ? root.chipSize : root.iconIsDot ? 8 : root.iconSource !== "" ? imageSize : iconText.implicitWidth
            implicitHeight: root.hasChip ? root.chipSize : root.iconIsDot ? 8 : root.iconSource !== "" ? imageSize : iconText.implicitHeight

            // LOOKS: chip and filled.
            Rectangle {
                anchors.fill: parent
                visible: root.hasChip || root.iconIsDot
                radius: root.look === "square" ? Math.min(5, BarStyle.radius) : width / 2
                color: root.look === "filled" || root.iconIsDot ? (root.onColor && root.iconIsDot ? BarColors.onAccent : root.paint) : root.onColor ? root.alpha(BarColors.onAccent, 0.18) : root.alpha(root.paint, 0.2)

                Behavior on color {
                    ColorAnimation {
                        duration: BarStyle.anim(200)
                    }

                }

            }

            // ATTENTION: the icon fades in and out while pulse is true.
            SequentialAnimation on opacity {
                running: root.pulseOn && root.visible
                loops: Animation.Infinite
                onRunningChanged: {
                    if (!running)
                        iconBox.opacity = 1;

                }

                NumberAnimation {
                    to: 0.3
                    duration: 700
                    easing.type: Easing.InOutSine
                }

                NumberAnimation {
                    to: 1
                    duration: 700
                    easing.type: Easing.InOutSine
                }

            }

            // An image instead of the glyph (iconSource).
            Image {
                visible: root.iconSource !== "" && !root.iconIsDot
                anchors.centerIn: parent
                width: iconBox.imageSize
                height: iconBox.imageSize
                source: root.iconSource
                sourceSize.width: iconBox.imageSize * 2
                sourceSize.height: iconBox.imageSize * 2
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
            }

            Text {
                id: iconText

                visible: !root.iconIsDot && root.iconSource === ""
                anchors.centerIn: parent
                text: root.useTextIcon ? root.textIcon : root.icon
                color: root.shownIconColor
                font.family: root.useTextIcon ? BarStyle.font : BarStyle.iconFont
                font.pixelSize: root.useTextIcon ? BarStyle.labelSize : root.hasChip ? BarStyle.iconSize - 2 : BarStyle.iconSize

                Behavior on color {
                    ColorAnimation {
                        duration: BarStyle.anim(200)
                    }

                }

            }

        }

        // VARIANTS: the module's own drawing (customSource).
        Loader {
            id: customLoader

            active: root.customSource.toString() !== ""
            visible: active
            source: root.customSource
            onLoaded: {
                if ("module" in item)
                    item.module = root;

            }
        }

        // DISPLAY: the value as a bar, ring, ... (components/displays/<Name>.qml).
        Loader {
            id: displayLoader

            active: root.display !== "text"
            visible: active
            source: active ? Qt.resolvedUrl("displays/" + BarStyle.displayFiles[root.display] + ".qml") : ""
            onLoaded: {
                item.value = Qt.binding(() => {
                    return root.value;
                });
                item.color = Qt.binding(() => {
                    return root.onColor ? BarColors.onAccent : root.paint;
                });
                if ("history" in item)
                    item.history = Qt.binding(() => {
                    return root.history;
                });

            }
        }

        // Label. With maxLabelWidth set and a longer text, it scrolls
        // like a band: "text  ·  text" moving left, in a loop.
        Item {
            id: labelBox

            // Never wider than the bar in a vertical bar.
            readonly property int maxWidth: root.vertical ? BarStyle.moduleHeight - 2 : 100000
            // Space left for the label inside room (minus padding and icon).
            readonly property int roomForLabel: root.useRoom && root.room > 0 ? Math.max(1, root.room - BarStyle.modulePadding * 2 - (iconBox.visible ? iconBox.implicitWidth + BarStyle.iconSpacing : 0)) : 0
            // The tightest of maxLabelWidth and room, 0 = no limit.
            readonly property int fit: root.vertical ? 0 : root.maxLabelWidth > 0 && roomForLabel > 0 ? Math.min(root.maxLabelWidth, roomForLabel) : Math.max(root.maxLabelWidth, roomForLabel)
            // Scrolls only in a horizontal bar, when the text does not fit
            // and animations are on (else it is cut with "…").
            readonly property bool scrolls: root.scrollLabel && BarStyle.animate && fit > 0 && labelText.implicitWidth > fit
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
                    color: root.shownLabelColor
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
                    color: root.onColor || root.labelOnPaint ? root.shownLabelColor : BarColors.muted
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

        // EXPAND: slides open while the mouse is over the module.
        Item {
            id: expandBox

            readonly property bool open: root.expandOn && root.hovered && !BarEditor.active && !root.vertical

            visible: width > 0
            width: open ? expandLoader.implicitWidth : 0
            height: expandLoader.implicitHeight
            clip: true

            Loader {
                id: expandLoader

                active: expandBox.open || expandBox.width > 0
                sourceComponent: root.expand
                opacity: expandBox.open ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: BarStyle.anim(160)
                    }

                }

            }

            Behavior on width {
                NumberAnimation {
                    duration: BarStyle.anim(200)
                    easing.type: Easing.OutCubic
                }

            }

        }

    }

    // Clicks and scrolling. Under the expand area, so its buttons and
    // sliders get their own clicks.
    MouseArea {
        id: mouseArea

        z: -1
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

    // POPOUT: a card next to the bar, created only while open.
    LazyLoader {
        active: root.popoutOpen && root.popoutOn && root.visible
        onActiveChanged: {
            if (!active)
                root.popoutHovered = false;

        }

        BarPopout {
            module: root
            content: root.popout
            onHoveredChanged: root.popoutHovered = hovered
        }

    }

}
