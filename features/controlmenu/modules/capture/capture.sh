#!/usr/bin/env bash
#
# capture.sh
# ============================================================
#
# Purpose:
#     Screenshots, screen recordings and color picking for the
#     Control Menu Capture module and the Print keybinds.
#     Uses omasnap, gpu-screen-recorder and hyprpicker.
#
# Usage:
#     capture.sh screenshot region|window|display
#     capture.sh record region|display      Starts, or stops a running recording
#     capture.sh stop                       Stops a running recording
#     capture.sh status                     Prints "recording <start>" or "idle"
#     capture.sh colorpicker                Picks a color and copies its hex value
#
# Notifications:
#     - Screenshot saved: preview image, actions Open and Folder.
#     - Color copied: the hex value.
#     - Recordings send no notifications. While recording, the bar
#       shows a red dot and a timer (bar/modules/Recording.qml);
#       clicking it stops the recording.
#     - Only a failed recording (no file written) is reported.
#     - Each carries a Nerd Font glyph (x-quickshell-glyph hint).
#
# Customization (environment variables):
#     SCREENSHOT_DIR           default: ~/Pictures/Screenshots
#     RECORD_DIR               default: ~/Videos/Recordings
#     CAPTURE_DELAY            default: 0.3 (seconds before capturing,
#                              so the Control Menu has closed)
#
# Note:
#     Requires omasnap, gpu-screen-recorder, hyprpicker, slurp,
#     jq and libnotify (notify-send).
#     omasnap decides in its editor whether a screenshot is copied,
#     saved or both; the saved notification only appears when a
#     new file shows up in SCREENSHOT_DIR.
#
# ============================================================

set -u

SCREENSHOT_DIR="${SCREENSHOT_DIR:-$HOME/Pictures/Screenshots}"
RECORD_DIR="${RECORD_DIR:-$HOME/Videos/Recordings}"
DELAY="${CAPTURE_DELAY:-0.3}"
export OMASNAP_SCREENSHOT_DIR="$SCREENSHOT_DIR"

# Glyphs shown in the notifications ("none" shows no icon).
GLYPH_COLOR="󰏘"
GLYPH_INFO="󰋽"

# Start time of the running recording, read by the bar.
STATE_DIR="${XDG_RUNTIME_DIR:-/tmp}/quickshell-capture"
RECORDING_STARTED="$STATE_DIR/recording-started"

# Sends a notification. notify GLYPH [notify-send options] SUMMARY [BODY]
notify() {
	local glyph="$1"
	shift
	notify-send -a "Capture" -h "string:x-quickshell-glyph:$glyph" "$@"
}

# Sends a notification with buttons and runs the chosen one in the
# background. notify_actions GLYPH SUMMARY BODY FILE
# Buttons: Open (the file) and Folder (its folder); a click opens.
notify_actions() {
	local glyph="$1" summary="$2" body="$3" file="$4" icon_args=()
	[ "$glyph" = "image" ] && icon_args=(-i "$file") || icon_args=(-h "string:x-quickshell-glyph:$glyph")
	(
		action="$(notify-send -a "Capture" "${icon_args[@]}" --wait \
			--action=default=Open --action=open=Open --action=folder=Folder \
			"$summary" "$body")"
		case "$action" in
		default | open) xdg-open "$file" ;;
		folder) xdg-open "$(dirname "$file")" ;;
		esac
	) >/dev/null 2>&1 &
}

# Returns the name of the focused monitor, e.g. "DP-1".
focused_output() {
	hyprctl monitors -j | jq -r '.[] | select(.focused) | .name'
}

# Opens omasnap; notifies with a preview when a new file is saved.
screenshot() {
	local mode="${1:-region}" marker
	mkdir -p "$SCREENSHOT_DIR" "$STATE_DIR"
	marker="$STATE_DIR/screenshot-start"
	touch "$marker"
	sleep "$DELAY"
	case "$mode" in
	region) omasnap --capture-region ;;
	window) omasnap --capture-window ;;
	display) omasnap --capture-fullscreen ;;
	*)
		echo "Unknown screenshot mode: $mode" >&2
		exit 2
		;;
	esac
	# The newest image saved since the screenshot started, if any.
	local file
	file="$(find "$SCREENSHOT_DIR" -maxdepth 1 -type f -newer "$marker" \
		\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) \
		-printf '%T@ %p\n' 2>/dev/null | sort -n | tail -n1 | cut -d' ' -f2-)"
	if [ -n "$file" ]; then
		notify_actions image "Screenshot saved" "$(basename "$file")" "$file"
	fi
}

# Process names are cut to 15 characters, so gpu-screen-recorder
# (19) is matched on the full command line with -f instead of -x.
is_recording() {
	pgrep -f '^gpu-screen-recorder' >/dev/null
}

# Stops a running recording, if any.
stop_recording() {
	is_recording && pkill -INT -f '^gpu-screen-recorder'
	return 0
}

# Starts a recording, or stops the running one.
record() {
	if is_recording; then
		stop_recording
		return
	fi
	local mode="${1:-region}" file
	file="$RECORD_DIR/recording-$(date +%Y-%m-%d_%H-%M-%S).mp4"
	local args=(-f 60 -o "$file")
	mkdir -p "$RECORD_DIR"
	sleep "$DELAY"
	case "$mode" in
	region)
		local region
		region="$(slurp -f "%wx%h+%x+%y")" || exit 1
		args=(-w region -region "$region" "${args[@]}")
		;;
	display)
		args=(-w "$(focused_output)" "${args[@]}")
		;;
	*)
		echo "Unknown record mode: $mode" >&2
		exit 2
		;;
	esac

	mkdir -p "$STATE_DIR"
	date +%s >"$RECORDING_STARTED"
	gpu-screen-recorder "${args[@]}"
	rm -f "$RECORDING_STARTED"

	# Only a failed recording is reported.
	[ -f "$file" ] || notify "$GLYPH_INFO" -u critical "Recording failed" "No file was written"
}

# Picks a color, copies it and shows it in a notification.
colorpicker() {
	pkill -x hyprpicker && exit 0
	sleep "$DELAY"
	local color
	color="$(hyprpicker -a)" || exit 1
	[[ -n "$color" ]] && notify "$GLYPH_COLOR" "Color copied" "$color"
}

case "${1:-}" in
screenshot) screenshot "${2:-region}" ;;
record) record "${2:-region}" ;;
stop) stop_recording ;;
status) is_recording && echo "recording $(cat "$RECORDING_STARTED" 2>/dev/null)" || echo idle ;;
colorpicker) colorpicker ;;
*)
	echo "Usage: capture.sh screenshot|record|stop|status|colorpicker [mode]" >&2
	exit 2
	;;
esac
