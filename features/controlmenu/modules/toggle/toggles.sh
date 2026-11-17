#!/usr/bin/env bash
#
# toggles.sh
# ============================================================
#
# Purpose:
#     Reads and switches desktop toggles for the Control Menu
#     Toggle module.
#
# Usage:
#     toggles.sh status                  Prints the state of every toggle as JSON
#     toggles.sh toggle screensaver      Allows or blocks the screensaver
#     toggles.sh toggle nightlight       Warm screen on/off (hyprsunset)
#     toggles.sh toggle idle             Idle lock on/off (hypridle)
#     toggles.sh toggle bar              Shows or hides the Quickshell top bar
#     toggles.sh toggle caffeine         Keeps the computer awake
#     toggles.sh toggle airplane         All wireless off/on (rfkill)
#     toggles.sh toggle hyprland <name>  A Hyprland setting: gaps, borders,
#                                        rounding, blur, shadows, animations,
#                                        dim, master (layout)
#
# Customization (environment variables):
#     TOGGLE_NIGHTLIGHT_TEMP   default: 4000 (Kelvin when nightlight is on)
#     QS_CONFIG                default: ~/.config/quickshell (passed to qs -p)
#
# Note:
#     Requires hyprsunset, hypridle and quickshell (qs).
#     The screensaver toggle only writes a flag file:
#         ~/.local/state/quickshell/toggles/screensaver-off
#     Your hypridle.conf decides what happens with it.
#     The top bar is controlled through the IpcHandler "topbar"
#     in bar/Bar.qml.
#
#     caffeine:      a systemd-inhibit lock (hypridle respects it) and the
#                    flag $XDG_RUNTIME_DIR/quickshell-caffeine, which the
#                    caffeine bar plugin reads. Cleared at reboot.
#     hyprland:      hyprland.lua next to this script runs inside Hyprland
#                    (hyprctl dispatch + hl.config), so changes are live and
#                    "hyprctl reload" puts your config back.
#     Power profile and charge limit: see setup/battery/battery.sh
#                    (Control Menu › Setup › Power › Battery).
#
# ============================================================

set -u

STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/toggles"
RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp}"
NIGHTLIGHT_TEMP="${TOGGLE_NIGHTLIGHT_TEMP:-4000}"
QS_CONFIG="${QS_CONFIG:-$HOME/.config/quickshell}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HYPR_LUA="$SCRIPT_DIR/hyprland.lua"
mkdir -p "$STATE_DIR"

# Prints "true" or "false" depending on the exit code of a command.
as_bool() {
	if "$@"; then echo true; else echo false; fi
}

# Indicates whether a process with this exact name is running.
running() {
	pgrep -x "$1" >/dev/null
}

# Calls an IPC function in the running Quickshell instance.
qs_ipc() {
	qs ipc -p "$QS_CONFIG" call "$@" 2>/dev/null
}

# ------------------------------------------------------------
# Screensaver: a flag file that hypridle.conf can check.
# ------------------------------------------------------------

screensaver_on() {
	[[ ! -f "$STATE_DIR/screensaver-off" ]]
}

screensaver_toggle() {
	if screensaver_on; then
		touch "$STATE_DIR/screensaver-off"
	else
		rm -f "$STATE_DIR/screensaver-off"
	fi
}

# ------------------------------------------------------------
# Nightlight: hyprsunset at a warm temperature.
# ------------------------------------------------------------

nightlight_on() {
	running hyprsunset && [[ -f "$STATE_DIR/nightlight-on" ]]
}

nightlight_toggle() {
	if nightlight_on; then
		hyprctl hyprsunset identity >/dev/null
		rm -f "$STATE_DIR/nightlight-on"
	else
		if ! running hyprsunset; then
			setsid -f hyprsunset >/dev/null 2>&1
			sleep 0.5
		fi
		hyprctl hyprsunset temperature "$NIGHTLIGHT_TEMP" >/dev/null
		touch "$STATE_DIR/nightlight-on"
	fi
}

# ------------------------------------------------------------
# Idle lock: hypridle running or not.
# ------------------------------------------------------------

idle_on() {
	running hypridle
}

idle_toggle() {
	if idle_on; then
		pkill -x hypridle
	else
		setsid -f hypridle >/dev/null 2>&1
	fi
}

# ------------------------------------------------------------
# Top bar: the Quickshell bar, via IpcHandler "topbar".
# If Quickshell is not running, it is started (the bar is
# visible by default when the shell starts).
# ------------------------------------------------------------

bar_on() {
	[[ "$(qs_ipc topbar isVisible)" == "true" ]]
}

bar_toggle() {
	# Quickshell is running: just toggle the bar.
	if running qs || running quickshell; then
		qs_ipc topbar toggle || echo "Quickshell is running but has no 'topbar' IPC target" >&2
		return
	fi
	# Quickshell is not running: start it (the bar is visible by default).
	setsid -f qs -p "$QS_CONFIG" >/dev/null 2>&1
}

# ------------------------------------------------------------
# Caffeine: an idle inhibitor, so the computer stays awake.
# ------------------------------------------------------------

CAFFEINE_FLAG="$RUNTIME_DIR/quickshell-caffeine"
CAFFEINE_WHO="quickshell-caffeine"

caffeine_on() {
	[[ -f "$CAFFEINE_FLAG" ]]
}

caffeine_toggle() {
	if caffeine_on; then
		pkill -f "systemd-inhibit --what=idle --who=$CAFFEINE_WHO" 2>/dev/null
		rm -f "$CAFFEINE_FLAG"
	else
		setsid -f systemd-inhibit --what=idle --who="$CAFFEINE_WHO" \
			--why="Caffeine is on" --mode=block sleep infinity >/dev/null 2>&1
		touch "$CAFFEINE_FLAG"
	fi
}

# ------------------------------------------------------------
# Airplane mode: every wireless device blocked (rfkill).
# On when at least one device exists and all are blocked.
# ------------------------------------------------------------

airplane_on() {
	local states
	states=$(rfkill -n -o SOFT 2>/dev/null)
	[[ -n "$states" ]] && ! grep -q "unblocked" <<<"$states"
}

airplane_toggle() {
	if airplane_on; then
		rfkill unblock all
	else
		rfkill block all
	fi
}

# ------------------------------------------------------------
# Hyprland: settings changed live through hyprland.lua.
# ------------------------------------------------------------

# Runs Lua inside Hyprland with the helpers from hyprland.lua.
# $1: Lua that ends by returning the shell command to run (a string).
hypr_lua() {
	local helpers
	helpers=$(<"$HYPR_LUA") || return 1
	hyprctl dispatch "hl.dsp.exec_cmd((function()
$helpers
$1
end)())" >/dev/null 2>&1
}

hyprland_toggle() {
	[[ "${1:-}" =~ ^[a-z]+$ ]] || { echo "Usage: toggles.sh toggle hyprland <name>" >&2; return 2; }
	hypr_lua "qs_toggle('$1') return 'true'"
}

# Prints the Hyprland toggles as JSON, e.g. {"gaps":true,...}.
# Hyprland writes the answer to a file, so this waits up to a second for it.
hyprland_status() {
	local file="$RUNTIME_DIR/quickshell-hyprland-toggles.json"
	rm -f "$file"
	hypr_lua "return \"printf '%s' '\" .. qs_status() .. \"' > $file\""
	for _ in $(seq 20); do
		[[ -s "$file" ]] && { cat "$file"; return; }
		sleep 0.05
	done
	echo "{}"
}

# ------------------------------------------------------------

status() {
	printf '{"screensaver":%s,"nightlight":%s,"idle":%s,"bar":%s,"caffeine":%s,"airplane":%s,"hyprland":%s}\n' \
		"$(as_bool screensaver_on)" \
		"$(as_bool nightlight_on)" \
		"$(as_bool idle_on)" \
		"$(as_bool bar_on)" \
		"$(as_bool caffeine_on)" \
		"$(as_bool airplane_on)" \
		"$(hyprland_status)"
}

case "${1:-}" in
status) status ;;
toggle)
	case "${2:-}" in
	screensaver) screensaver_toggle ;;
	nightlight) nightlight_toggle ;;
	idle) idle_toggle ;;
	bar) bar_toggle ;;
	caffeine) caffeine_toggle ;;
	airplane) airplane_toggle ;;
	hyprland) hyprland_toggle "${3:-}" ;;
	*)
		echo "Unknown toggle: ${2:-}" >&2
		exit 2
		;;
	esac
	;;
*)
	echo "Usage: toggles.sh status | toggle screensaver|nightlight|idle|bar|caffeine|airplane|hyprland <name>" >&2
	exit 2
	;;
esac
