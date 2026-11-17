#!/usr/bin/env bash
#
# sync-greeter.sh
# ============================================================
#
# Copies the greeter to /etc/greetd so the login screen gets the style and
# colors you picked, and the same components (login/) as your lock screen.
# Control Menu › Style › Greeter runs it when you pick a style (never for a
# preview).
#
#     greeter.qml, login/            → /etc/greetd/quickshell/
#     state/greeter.json             → /etc/greetd/quickshell/greeter.json
#     your weather place (weather.json) → greeter.json "weather"
#     your screensaver designs       → features/screensaver/designs/ (the Live style),
#                                       with a small appearance/ stand-in for their colors
#     your wallpaper (awww shows now) → /var/lib/qs-greeter/wallpaper
#
# Usage:
#     sync-greeter.sh             copy greeter, components, style and background
#     sync-greeter.sh --configs   also install greetd's config.toml
#                                 and the greeter's hyprland.lua
#     sync-greeter.sh --preview <style>
#                                 build the same greeter in a temporary folder
#                                 and run it in test mode; nothing is copied
#                                 to /etc and no password is asked.
#
# Note:
#     Asks for your password (sudo) for the copy into /etc.
#     The background is always your wallpaper (Style › Background).
#     /var/lib/qs-greeter is yours and readable by the greeter user, so
#     services/WallpaperService.qml copies every new wallpaper there and the
#     login screen follows without another sync.
#
# ============================================================

set -euo pipefail

PREVIEW_STYLE=""
if [[ "${1:-}" == "--preview" ]]; then
    PREVIEW_STYLE="${2:?--preview needs a style id, e.g. classic}"
fi

SRC="${QS_CONFIG:-$HOME/.config/quickshell}"
DEST="${GREETER_DEST:-/etc/greetd/quickshell}"
CACHE="/var/cache/qs-greeter"
SHARED="${GREETER_SHARED:-/var/lib/qs-greeter}"
SUDO="${SUDO-sudo}"

for path in greeter.qml login greeter/config.toml greeter/hyprland.lua; do
    if [[ ! -e "$SRC/$path" ]]; then
        echo "Missing $SRC/$path" >&2
        exit 1
    fi
done

# Build everything in a temporary folder first, as you, then copy it in one go.
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
cp "$SRC/greeter.qml" "$STAGE/greeter.qml"
cp -r "$SRC/login" "$STAGE/login"
# The screensaver designs for the Live style, at the same relative place as in
# your config, so their import "../../../appearance" finds the stand-in below.
if [[ -d "$SRC/features/screensaver/designs" ]]; then
    mkdir -p "$STAGE/features/screensaver"
    cp -r "$SRC/features/screensaver/designs" "$STAGE/features/screensaver/designs"
fi

# greeter.json and the background, from state/greeter.json, appearance.json (theme) and the theme.
WALLPAPER=$( (awww query 2>/dev/null || swww query 2>/dev/null) | sed -n 's/.*image: *//p' | head -n1 || true)
python3 - "$SRC" "$STAGE" "$WALLPAPER" "$PREVIEW_STYLE" "$SHARED" <<'PY'
import json, os, shutil, sys
src, stage, wallpaper, preview_style, shared = sys.argv[1:6]
def load(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}
appearance = load(os.path.join(src, "state", "appearance.json"))
# Its own file since the split; an old appearance.json block still works.
greeter = load(os.path.join(src, "state", "greeter.json")) or appearance.get("greeter", {})
# A preview shows the given style instead of the saved one.
style = preview_style or greeter.get("style", "classic")
out = {"style": style, "background": ""}
if wallpaper and os.path.isfile(wallpaper):
    if preview_style:
        # The preview's own copy, next to its greeter.qml.
        name = "background" + os.path.splitext(wallpaper)[1].lower()
        shutil.copy(wallpaper, os.path.join(stage, name))
        out["background"] = name
    else:
        # The installed greeter reads the shared copy WallpaperService keeps fresh.
        out["background"] = os.path.join(shared, "wallpaper")
else:
    print("No wallpaper found (is awww running?): the greeter will be black", file=sys.stderr)
# The weather place, for login styles that show the weather (Profile).
weather = load(os.path.join(src, "state", "weather.json")) or appearance.get("weather", {})
place = weather.get("place") if isinstance(weather, dict) else None
if isinstance(place, dict) and "lat" in place and "lon" in place:
    out["weather"] = {"place": {"name": place.get("name", ""), "lat": place["lat"], "lon": place["lon"]}}
theme = load(os.path.join(src, "themes", appearance.get("theme", ""), "theme.json"))
colors = {k: v for k, v in theme.get("colors", {}).items() if k in ("accent", "error", "warning", "success", "background", "surface", "textPrimary", "textSecondary", "border")}
if colors:
    out["colors"] = colors
# The chosen screensaver design, for the Live style.
screensaver = load(os.path.join(src, "state", "screensaver.json")) or appearance.get("screensaver", {})
if isinstance(screensaver, dict) and screensaver.get("design"):
    out["screensaver"] = {"design": screensaver["design"]}
# A small stand-in for appearance/ so the screensaver designs can run in the
# greeter: Theme and Appearance with the theme's colors from greeter.json.
shim = os.path.join(stage, "appearance")
os.makedirs(shim, exist_ok=True)
with open(os.path.join(shim, "qmldir"), "w", encoding="utf-8") as f:
    f.write("singleton Theme 1.0 Theme.qml\nsingleton Appearance 1.0 Appearance.qml\n")
with open(os.path.join(shim, "Appearance.qml"), "w", encoding="utf-8") as f:
    f.write("""pragma Singleton
import QtQuick
import Quickshell

// Written by scripts/sync-greeter.sh: a stand-in for appearance/Appearance.qml
// in the greeter, so the screensaver designs can read their settings.
Singleton {
    readonly property var data: ({})
}
""")
with open(os.path.join(shim, "Theme.qml"), "w", encoding="utf-8") as f:
    f.write("""pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Written by scripts/sync-greeter.sh: a stand-in for appearance/Theme.qml in
// the greeter. Colors come from "colors" in ../greeter.json (your theme).
Singleton {
    id: root

    property var colors: ({})
    readonly property color background: root.colors.background ?? "#000000"
    readonly property color surface: root.colors.surface ?? "#1a1a1a"
    readonly property color surfaceHover: root.surface
    readonly property color textPrimary: root.colors.textPrimary ?? "#ffffff"
    readonly property color textSecondary: root.colors.textSecondary ?? "#9a9a9a"
    readonly property color accent: root.colors.accent ?? "#0082fc"
    readonly property color border: root.colors.border ?? "#333333"
    readonly property color success: root.colors.success ?? "#50fa7b"
    readonly property color warning: root.colors.warning ?? "#ffd700"
    readonly property color error: root.colors.error ?? "#ff5555"
    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property int fontSmall: 12
    readonly property int fontMedium: 14
    readonly property int fontLarge: 18
    readonly property int fontTitle: 24
    readonly property int spacingXs: 4
    readonly property int spacingSm: 8
    readonly property int spacingMd: 12
    readonly property int spacingLg: 16
    readonly property int spacingXl: 24
    readonly property int radiusSm: 6
    readonly property int radiusMd: 10
    readonly property int radiusLg: 14
    readonly property int radiusXl: 20
    readonly property bool animationsEnabled: true
    readonly property int animationDuration: 200

    function named(name) {
        return root.accent;
    }

    FileView {
        path: Qt.resolvedUrl("../greeter.json").toString().replace("file://", "")
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                root.colors = JSON.parse(text()).colors ?? {};
            } catch (error) {
                root.colors = {};
            }
        }
    }
}
""")
with open(os.path.join(stage, "greeter.json"), "w", encoding="utf-8") as f:
    json.dump(out, f, indent=2)
print(f"→ Style {style}, background {out['background'] or 'none'}")
PY

if [[ -n "$PREVIEW_STYLE" ]]; then
    # Test mode (no greetd): any password is accepted, Esc or "Close test" ends it.
    qs -p "$STAGE/greeter.qml"
    exit 0
fi

echo "→ Copying greeter to $DEST"
# Start clean, so files from older layouts don't linger
$SUDO rm -rf "$DEST"
$SUDO mkdir -p "$DEST"
$SUDO cp -r "$STAGE/." "$DEST/"
$SUDO chmod -R a+rX "$DEST"

echo "→ Preparing $SHARED (your wallpaper, readable by the greeter)"
$SUDO install -d -m 755 -o "$(id -un)" -g "$(id -gn)" "$SHARED"
if [[ -n "$WALLPAPER" && -f "$WALLPAPER" ]]; then
    cp -f "$WALLPAPER" "$SHARED/wallpaper"
    chmod 644 "$SHARED/wallpaper"
fi

echo "→ Preparing $CACHE (remembers last user and session)"
$SUDO mkdir -p "$CACHE"
$SUDO chown greeter:greeter "$CACHE" 2>/dev/null || true

if [[ "${1:-}" == "--configs" ]]; then
    echo "→ Installing greetd config.toml and hyprland.lua"
    $SUDO cp "$SRC/greeter/config.toml" /etc/greetd/config.toml
    $SUDO cp "$SRC/greeter/hyprland.lua" /etc/greetd/hyprland.lua
    $SUDO rm -f /etc/greetd/hyprland.conf
fi

echo
echo "Done. Test it: qs -p $DEST/greeter.qml"
