#!/usr/bin/env bash
#
# qr.sh
# ============================================================
#
# Purpose:
#     Reads and makes QR codes, for Control Menu › Trigger › QR code.
#
# Usage:
#     qr.sh read     Select an area with a QR code; its text is copied
#     qr.sh create   Makes a QR code of the clipboard text and prints the
#                    image's path (QrWindow.qml shows it)
#
# Note:
#     Needs zbar (reading), qrencode (making), grim, slurp, wl-clipboard:
#         sudo pacman -S zbar qrencode grim slurp wl-clipboard
#
# ============================================================

set -u

IMAGE="${XDG_RUNTIME_DIR:-/tmp}/quickshell-qr.png"

notify() {
	notify-send -a "QR code" "$@"
}

need() {
	for tool in "$@"; do
		if ! command -v "$tool" >/dev/null; then
			notify "$tool is not installed" "sudo pacman -S zbar qrencode grim slurp wl-clipboard"
			exit 1
		fi
	done
}

case "${1:-}" in
read)
	need grim slurp zbarimg wl-copy
	region=$(slurp) || exit 0
	text=$(grim -g "$region" - | zbarimg -q --raw - 2>/dev/null)
	if [[ -z "$text" ]]; then
		notify "No QR code found" "Select the whole code, a little larger than it."
		exit 0
	fi
	printf '%s' "$text" | wl-copy
	notify "QR code copied" "$(head -c 160 <<<"$text")"
	;;
create)
	need qrencode wl-paste
	text=$(wl-paste --no-newline 2>/dev/null)
	if [[ -z "$text" ]]; then
		echo "The clipboard is empty - copy some text or a link first" >&2
		exit 1
	fi
	qrencode -o "$IMAGE" -s 10 -m 2 -- "$text" || exit 1
	echo "$IMAGE"
	;;
*)
	echo "Usage: qr.sh read | create" >&2
	exit 2
	;;
esac
