#!/usr/bin/env bash
#
# translate.sh
# ============================================================
#
# Purpose:
#     Translates text, for Control Menu › Trigger › Translate.
#
# Usage:
#     translate.sh <target language> <text>    e.g. translate.sh sv "Good morning"
#     Prints only the translation.
#
# Note:
#     Uses translate-shell (Google Translate, no account needed):
#         sudo pacman -S translate-shell
#     The source language is detected by itself.
#
# ============================================================

set -u

if ! command -v trans >/dev/null; then
	echo "translate-shell is not installed: sudo pacman -S translate-shell" >&2
	exit 1
fi

target="${1:?target language}"
shift
[[ "$target" =~ ^[a-z]{2,3}(-[A-Za-z]{2,4})?$ ]] || { echo "Not a language code: $target" >&2; exit 2; }

trans -brief -no-autocorrect ":$target" -- "$*" 2>/dev/null
