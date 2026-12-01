import QtQuick
import Quickshell.Wayland
import "../../../appearance"
import "../.."
import "../../components"
/**
 * title/Module.qml
 * ------------------------------------------------------------
 * The focused window's title.
 * Hidden in styles with "title: false".
 * Settings in "bar" in state/appearance.json:
 *   "titleFit": false       ignore the space between the sides (default true:
 *                           a long title gets shorter instead of covering them)
 *   "titleMaxLength": 50    cut after this many characters (default: no limit)
 *   "titleWidth": 400       widest it may be, in px (default: no limit)
 *   "titleScroll": true     scroll a long title instead of "…"
 */
BarModule {
    // Own color in colored looks (edit mode can change it).
    tint: "accent"
    readonly property string title: ToplevelManager.activeToplevel?.title ?? ""
    readonly property int maxLength: Appearance.data?.bar?.titleMaxLength ?? 0

    visible: BarStyle.showTitle && title !== ""
    label: maxLength > 0 && title.length > maxLength ? title.slice(0, maxLength) + "…" : title
    alwaysLabel: true
    labelColor: BarColors.muted
    useRoom: Appearance.data?.bar?.titleFit ?? true
    maxLabelWidth: Appearance.data?.bar?.titleWidth ?? 0
    scrollLabel: Appearance.data?.bar?.titleScroll ?? false
}