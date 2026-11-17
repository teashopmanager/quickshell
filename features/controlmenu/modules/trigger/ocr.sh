#!/usr/bin/env bash
#
# ocr.sh
# ============================================================
#
# Purpose:
#     Copies the text inside a part of the screen (OCR), for
#     Control Menu › Trigger › Text from screen.
#     Select an area with the mouse; the text ends up on the clipboard.
#
# Customization (environment variables):
#     OCR_LANGS   default: eng+swe (tesseract languages, "+" between)
#
# Note:
#     Needs grim, slurp, tesseract and its language data:
#         sudo pacman -S grim slurp tesseract tesseract-data-eng tesseract-data-swe
#     Languages that aren't installed are skipped.
#
# ============================================================

set -u

notify() {
	notify-send -a "Text from screen" "$@"
}

for tool in grim slurp tesseract wl-copy; do
	if ! command -v "$tool" >/dev/null; then
		notify "$tool is not installed" "sudo pacman -S grim slurp tesseract tesseract-data-eng tesseract-data-swe wl-clipboard"
		exit 1
	fi
done

# Only languages tesseract has, e.g. "eng+swe" -> "eng" if swe is missing.
installed=$(tesseract --list-langs 2>/dev/null | tail -n +2)
langs=""
IFS='+' read -ra wanted <<<"${OCR_LANGS:-eng+swe}"
for lang in "${wanted[@]}"; do
	grep -qx "$lang" <<<"$installed" && langs="${langs:+$langs+}$lang"
done
langs="${langs:-eng}"

region=$(slurp) || exit 0 # Esc: nothing to do
text=$(grim -g "$region" - | tesseract stdin stdout -l "$langs" 2>/dev/null | sed -e 's/[[:space:]]*$//' -e '/./,$!d')

if [[ -z "${text//[[:space:]]/}" ]]; then
	notify "No text found" "Try a larger area or clearer text."
	exit 0
fi

printf '%s' "$text" | wl-copy
notify "Text copied" "$(head -c 160 <<<"$text")"
