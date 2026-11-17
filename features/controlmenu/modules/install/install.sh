#!/usr/bin/env bash
# install.sh
# ------------------------------------------------------------
# Backend for Control Menu › Install.
#
# Commands:
#   list repo|aur                   Package names, one per line
#   installed                       Installed package names
#   info repo|aur NAME              Package details (Key : Value lines)
#   install repo|aur NAME...        Installs in the background
#   webapp NAME URL [ICON_URL]      Creates a web app launcher
#   list-installed repo|aur         Installed repo or AUR packages
#   local-info NAME                 Details of an installed package,
#                                   plus what removing it would remove
#   remove repo|aur NAME...         Removes in the background
#   webapps                         Web apps made by this script
#   webapp-info ID                  Details of a web app
#   webapp-remove ID...             Deletes web apps and their icons
#
# Notes:
#   - AUR uses yay (change AUR_HELPER to use paru).
#   - Installing and removing run in the background when pacman
#     may run without a password (/etc/sudoers.d/10-pacman).
#     Otherwise they open TERMINAL so sudo can ask, and exit with 3.
#   - Progress is printed to stdout, errors to stderr; a desktop
#     notification is sent when done, if notify-send exists.
#   - Notifications carry a Nerd Font glyph in the hint
#     x-quickshell-glyph (see GLYPH_* below); "none" hides the icon.
#   - Web apps open in the first Chromium-based browser found,
#     in its --app mode, like Omarchy.
#   - Web apps are written to ~/.local/share/applications, where
#     the App Launcher finds them. They are recognised by
#     "WebApp" in their Categories line.
#   - Removing uses pacman -Rns: the package, its unused
#     dependencies and its saved configuration files.
# ------------------------------------------------------------
set -euo pipefail

AUR_HELPER="${AUR_HELPER:-yay}"
# Glyphs shown in the notifications ("none" shows no icon).
GLYPH_INSTALLED="󰏓"
GLYPH_REMOVED="󰆴"
GLYPH_FAILED="󰅚"
TERMINAL="${TERMINAL:-kitty}"
APP_DIR="$HOME/.local/share/applications"
ICON_DIR="$APP_DIR/icons"

die() { echo "$*" >&2; exit 1; }

# Package names may only contain these characters.
valid_name() { [[ "$1" =~ ^[a-zA-Z0-9@._+-]+$ ]]; }

need_aur_helper() {
    command -v "$AUR_HELPER" >/dev/null 2>&1 || die "$AUR_HELPER is not installed"
}

cmd_list() {
    case "${1:-}" in
        repo) pacman -Slq | sort -u ;;
        aur) need_aur_helper; "$AUR_HELPER" -Slqa | sort -u ;;
        *) die "usage: list repo|aur" ;;
    esac
}

cmd_info() {
    local source="${1:-}" name="${2:-}"
    valid_name "$name" || die "invalid package name"
    case "$source" in
        repo) LC_ALL=C pacman -Si "$name" ;;
        aur) need_aur_helper; LC_ALL=C "$AUR_HELPER" -Sia "$name" ;;
        *) die "usage: info repo|aur NAME" ;;
    esac
}

# True when pacman may run as root without a password.
pacman_without_password() { sudo -n -l /usr/bin/pacman >/dev/null 2>&1; }

# notify GLYPH [notify-send options] SUMMARY
notify() {
    local glyph="$1"; shift
    command -v notify-send >/dev/null 2>&1 || return 0
    notify-send -a "Control Menu" -h "string:x-quickshell-glyph:$glyph" "$@" || true
}

# Runs a command in a terminal that stays open until a key is pressed.
run_in_terminal() {
    setsid -f "$TERMINAL" --class=install-floating -e bash -c \
        "$*; echo; read -rsn1 -p 'Done. Press any key to close.'" >/dev/null 2>&1
    exit 3
}

# Runs a command in the background and reports the result.
# run_in_background GLYPH DONE_TEXT FAILED_TEXT COMMAND...
run_in_background() {
    local glyph="$1" done_text="$2" failed_text="$3"; shift 3
    if "$@"; then
        notify "$glyph" "$done_text"
    else
        notify "$GLYPH_FAILED" -u critical "$failed_text"
        exit 1
    fi
}

cmd_install() {
    local source="${1:-}"; shift || true
    [ "$#" -gt 0 ] || die "no packages given"
    for name in "$@"; do valid_name "$name" || die "invalid package name: $name"; done
    case "$source" in
        repo)
            pacman_without_password || run_in_terminal "sudo pacman -S --needed $*"
            run_in_background "$GLYPH_INSTALLED" "Installed $*" "Could not install $*" \
                sudo -n pacman -S --needed --noconfirm "$@"
            ;;
        aur)
            need_aur_helper
            pacman_without_password || run_in_terminal "$AUR_HELPER -S --needed $*"
            run_in_background "$GLYPH_INSTALLED" "Installed $*" "Could not install $*" \
                "$AUR_HELPER" -S --needed --noconfirm --answerdiff None --answerclean None --removemake "$@"
            ;;
        *) die "usage: install repo|aur NAME..." ;;
    esac
}

find_browser() {
    local browser
    for browser in chromium google-chrome-stable brave brave-browser vivaldi-stable microsoft-edge-stable helium-browser; do
        if command -v "$browser" >/dev/null 2>&1; then echo "$browser"; return; fi
    done
    die "No Chromium-based browser found (chromium, chrome, brave, vivaldi or edge)"
}

cmd_webapp() {
    local name="${1:-}" url="${2:-}" icon_url="${3:-}"
    [ -n "$name" ] || die "Name is empty"
    [[ "$url" =~ ^https?:// ]] || url="https://$url"
    [[ "$url" =~ ^https?://[^[:space:]]+$ ]] || die "URL is not valid"
    local browser file_id icon="applications-internet"
    browser="$(find_browser)"
    # File name: lower case, spaces to dashes, only safe characters.
    file_id="$(printf '%s' "$name" | tr '[:upper:] ' '[:lower:]-' | tr -cd 'a-z0-9._-')"
    [ -n "$file_id" ] || die "Name must contain letters or digits"
    mkdir -p "$APP_DIR" "$ICON_DIR"
    if [ -n "$icon_url" ]; then
        [[ "$icon_url" =~ ^https?:// ]] || icon_url="https://$icon_url"
        if curl -fsSL --max-time 15 -o "$ICON_DIR/$file_id.png" "$icon_url"; then
            icon="$ICON_DIR/$file_id.png"
        else
            echo "Icon could not be downloaded, using the default icon" >&2
        fi
    fi
    cat > "$APP_DIR/$file_id.desktop" <<DESKTOP
[Desktop Entry]
Version=1.0
Type=Application
Name=$name
Comment=$name web app
Exec=$browser --app="$url"
Icon=$icon
Terminal=false
StartupNotify=true
Categories=Network;WebApp;
DESKTOP
    chmod +x "$APP_DIR/$file_id.desktop"
    command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APP_DIR" >/dev/null 2>&1 || true
    echo "$APP_DIR/$file_id.desktop"
}

cmd_list_installed() {
    case "${1:-}" in
        repo) pacman -Qqn ;;
        aur) pacman -Qqm ;;
        *) die "usage: list-installed repo|aur" ;;
    esac
}

cmd_remove() {
    local source="${1:-}"; shift || true
    [ "$#" -gt 0 ] || die "no packages given"
    case "$source" in repo|aur) ;; *) die "usage: remove repo|aur NAME..." ;; esac
    for name in "$@"; do valid_name "$name" || die "invalid package name: $name"; done
    pacman_without_password || run_in_terminal "sudo pacman -Rns $*"
    run_in_background "$GLYPH_REMOVED" "Removed $*" "Could not remove $*" \
        sudo -n pacman -Rns --noconfirm "$@"
}

# Details of an installed package, and everything -Rns would remove.
cmd_local_info() {
    local name="${1:-}" removes
    valid_name "$name" || die "invalid package name"
    LC_ALL=C pacman -Qi "$name"
    removes="$(LC_ALL=C pacman -Rns --print --print-format '%n' "$name" 2>&1 | tr '\n' ' ')"
    printf 'Removes         : %s\n' "$removes"
}

# Web app ids are the desktop file names without .desktop.
valid_id() { [[ "$1" =~ ^[a-z0-9._-]+$ ]]; }

cmd_webapps() {
    local file
    for file in "$APP_DIR"/*.desktop; do
        [ -f "$file" ] || continue
        grep -q '^Categories=.*WebApp' "$file" && basename "$file" .desktop
    done | sort
}

# Prints one field from a desktop file.
desktop_field() { sed -n "s/^$2=//p" "$1" | head -n1; }

cmd_webapp_info() {
    local id="${1:-}" file
    valid_id "$id" || die "invalid web app"
    file="$APP_DIR/$id.desktop"
    [ -f "$file" ] || die "web app not found"
    local exec_line
    exec_line="$(desktop_field "$file" Exec)"
    printf '%-10s : %s\n' \
        "Name" "$(desktop_field "$file" Name)" \
        "URL" "$(printf '%s' "$exec_line" | sed -n 's/.*--app="\{0,1\}\([^" ]*\).*/\1/p')" \
        "Browser" "${exec_line%% *}" \
        "Icon" "$(desktop_field "$file" Icon)" \
        "File" "$file"
}

cmd_webapp_remove() {
    [ "$#" -gt 0 ] || die "no web apps given"
    local id file icon
    for id in "$@"; do
        valid_id "$id" || die "invalid web app: $id"
        file="$APP_DIR/$id.desktop"
        [ -f "$file" ] || continue
        grep -q '^Categories=.*WebApp' "$file" || die "$id is not a web app"
        icon="$(desktop_field "$file" Icon)"
        # Only icons this script downloaded are deleted.
        [[ "$icon" == "$ICON_DIR/"* ]] && rm -f "$icon"
        rm -f "$file"
    done
    command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APP_DIR" >/dev/null 2>&1 || true
}

command="${1:-}"; shift || true
case "$command" in
    list) cmd_list "$@" ;;
    installed) pacman -Qq ;;
    info) cmd_info "$@" ;;
    install) cmd_install "$@" ;;
    webapp) cmd_webapp "$@" ;;
    list-installed) cmd_list_installed "$@" ;;
    local-info) cmd_local_info "$@" ;;
    remove) cmd_remove "$@" ;;
    webapps) cmd_webapps ;;
    webapp-info) cmd_webapp_info "$@" ;;
    webapp-remove) cmd_webapp_remove "$@" ;;
    *) die "usage: install.sh list|installed|info|install|webapp|list-installed|local-info|remove|webapps|webapp-info|webapp-remove ..." ;;
esac
