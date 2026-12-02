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
 * Settings in state/bar.json:
 *   "titleFit": false       ignore the space between the sides (default true:
 *                           a long title gets shorter instead of covering them)
 *   "titleMaxLength": 50    cut after this many characters (default: no limit)
 *   "titleWidth": 400       widest it may be, in px (default: no limit)
 *   "titleScroll": true     scroll a long title instead of "…"
 * Variants (edit mode): Text (the title), App + text (the app's icon
 * first), App name ("Brave"), Class (the app id, handy for window rules).
 *
 * Category: Desktop (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "accent"
    readonly property string title: ToplevelManager.activeToplevel?.title ?? ""
    // The focused app's id / class ("kitty", "brave-browser").
    readonly property string appId: ToplevelManager.activeToplevel?.appId ?? ""
    readonly property string text: root.variant === "appname" ? BarApps.name(root.appId) : root.variant === "class" ? root.appId : root.title

    variants: ["text", "app", "appname", "class"]
    variantLabels: ({
        "app": "App + text",
        "appname": "App name"
    })
    iconSource: root.variant === "app" ? BarApps.icon(root.appId) : ""
    readonly property int maxLength: Appearance.data?.bar?.titleMaxLength ?? 0

    visible: BarStyle.showTitle && title !== ""
    label: maxLength > 0 && text.length > maxLength ? text.slice(0, maxLength) + "…" : text
    alwaysLabel: true
    labelColor: BarColors.muted
    useRoom: Appearance.data?.bar?.titleFit ?? true
    maxLabelWidth: Appearance.data?.bar?.titleWidth ?? 0
    scrollLabel: Appearance.data?.bar?.titleScroll ?? false
}