#!/usr/bin/env bash
#
# update.sh
# ============================================================
#
# Purpose:
#     System and firmware updates for Control Menu › System › Update.
#     Runs in a terminal, so you can follow along and answer questions.
#
# Usage:
#     update.sh system     Packages from the repos and the AUR (yay -Syu)
#     update.sh firmware   BIOS, SSD, Thunderbolt... through fwupd (LVFS)
#
# Note:
#     firmware needs fwupd:  sudo pacman -S fwupd
#     Firmware updates often finish at the next reboot.
#
# ============================================================

set -u

BOLD=$'\e[1m'
DIM=$'\e[2m'
RESET=$'\e[0m'

finish() {
	echo
	read -rp "${DIM}Press Enter to close${RESET}" _
}

system() {
	echo "${BOLD}System update${RESET}"
	echo
	if command -v yay >/dev/null; then
		yay -Syu
	else
		sudo pacman -Syu
	fi
}

firmware() {
	echo "${BOLD}Firmware update${RESET}"
	echo
	if ! command -v fwupdmgr >/dev/null; then
		echo "fwupd is not installed:"
		echo "    sudo pacman -S fwupd"
		return
	fi
	fwupdmgr refresh --force
	echo
	# get-updates exits non-zero when there is nothing to install.
	if fwupdmgr get-updates; then
		echo
		fwupdmgr update
	fi
}

case "${1:-}" in
system) system ;;
firmware) firmware ;;
*)
	echo "Usage: update.sh system | firmware" >&2
	exit 2
	;;
esac
finish
