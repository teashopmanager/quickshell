/**
 * BarPopout.qml
 * ------------------------------------------------------------
 * Purpose: the small card a module shows on hover (BarModule "popout").
 * It opens next to the bar: below a top bar, above a bottom bar, and
 * beside a left/right bar, and fades in. You never create it yourself:
 * set "popout" on a BarModule and BarModule creates this while it's open.
 *
 * HOW TO MODIFY:
 *   CARD LOOK:   padding, radius and colors are in the Rectangle below.
 *   DISTANCE:    gap (px between the module and the card).
 *
 * NOTE: the content Component is loaded inside the card; it can use
 * PopoutRow for "name  value" lines, or anything else.
 */
import ".."
import "../../appearance"
import QtQuick
import Quickshell

PopupWindow {
    id: root

    // The BarModule the card belongs to.
    property Item module: null
    // What goes in the card.
    property Component content: null
    // px between the module and the card.
    property int gap: 6
    readonly property bool hovered: hoverHandler.hovered
    readonly property string position: BarStyle.position

    anchor.item: root.module
    // The anchor rectangle is the module grown by gap toward the desktop.
    anchor.rect.x: root.position === "right" ? -root.gap : 0
    anchor.rect.y: root.position === "bottom" ? -root.gap : 0
    anchor.rect.width: root.module ? root.module.width + (BarStyle.vertical ? root.gap : 0) : 0
    anchor.rect.height: root.module ? root.module.height + (BarStyle.vertical ? 0 : root.gap) : 0
    anchor.edges: root.position === "bottom" ? Edges.Top : root.position === "left" ? Edges.Right : root.position === "right" ? Edges.Left : Edges.Bottom
    anchor.gravity: anchor.edges
    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight
    color: "transparent"
    visible: true

    Rectangle {
        id: card

        readonly property int padding: Theme.spacingMd

        anchors.fill: parent
        implicitWidth: loader.implicitWidth + padding * 2
        implicitHeight: loader.implicitHeight + padding * 2
        radius: Theme.radiusLg
        color: Qt.rgba(BarColors.base.r, BarColors.base.g, BarColors.base.b, Math.max(0.92, Theme.surfaceOpacity))
        border.width: 1
        border.color: BarColors.border
        opacity: 0
        Component.onCompleted: opacity = 1

        HoverHandler {
            id: hoverHandler
        }

        Loader {
            id: loader

            x: card.padding
            y: card.padding
            sourceComponent: root.content
        }

        Behavior on opacity {
            NumberAnimation {
                duration: BarStyle.anim(140)
            }

        }

    }

}
