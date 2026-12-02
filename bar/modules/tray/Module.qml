import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import "../.."
/**
 * tray/Module.qml
 * ------------------------------------------------------------
 * tray: icons from programs running in the background (Discord, Steam, ...).
 *   left click    open the program (or its menu, if it only has a menu)
 *   right click   its menu
 *   middle click  its second action
 *   scroll        passed on to the program
 * Hidden when no program has a tray icon.
 * Not a BarModule: it shows one icon per program.
 *
 * Category: Desktop (groups it in edit mode's Add plugin list)
 */
Item {
    id: root

    readonly property bool vertical: BarStyle.vertical
    // Menus open below a top bar and above a bottom bar.
    readonly property bool menuAbove: BarStyle.position === "bottom"

    visible: repeater.count > 0
    implicitWidth: vertical ? BarStyle.moduleHeight : icons.implicitWidth + BarStyle.modulePadding * 2
    implicitHeight: vertical ? icons.implicitHeight + BarStyle.modulePadding * 2 : BarStyle.moduleHeight

    Grid {
        id: icons

        anchors.centerIn: parent
        rows: root.vertical ? -1 : 1
        columns: root.vertical ? 1 : -1
        spacing: BarStyle.iconSpacing

        Repeater {
            id: repeater

            model: SystemTray.items

            delegate: Item {
                id: entry

                required property SystemTrayItem modelData

                width: BarStyle.iconSize
                height: BarStyle.iconSize

                IconImage {
                    anchors.fill: parent
                    source: entry.modelData.icon
                    asynchronous: true
                }

                MouseArea {
                    function openMenu() {
                        const point = entry.mapToItem(null, 0, root.menuAbove ? 0 : entry.height);
                        entry.modelData.display(entry.QsWindow.window, point.x, point.y);
                    }

                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: (mouse) => {
                        if (mouse.button === Qt.MiddleButton)
                            entry.modelData.secondaryActivate();
                        else if (mouse.button === Qt.LeftButton && !entry.modelData.onlyMenu)
                            entry.modelData.activate();
                        else if (entry.modelData.hasMenu)
                            openMenu();
                    }
                    onWheel: (wheel) => {
                        return entry.modelData.scroll(wheel.angleDelta.y, false);
                    }
                }
            }
        }
    }
}
