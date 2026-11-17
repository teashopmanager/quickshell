#!/usr/bin/env bash
#
# cleanup.sh
# ============================================================
#
# Purpose:
#     Frees disk space, for Control Menu › System › Clean up.
#     Shows what each step would free and asks before every step.
#
# Steps:
#     Package cache     keeps the 2 newest versions of installed packages,
#                       removes all versions of uninstalled ones (paccache)
#     AUR build cache   ~/.cache/yay
#     Unused packages   dependencies nothing needs anymore (pacman -Qdtq)
#     System logs       keeps the last 2 weeks (journalctl --vacuum-time)
#     Trash             ~/.local/share/Trash
#     Thumbnails        ~/.cache/thumbnails (rebuilt when needed)
#
# Note:
#     The package cache needs pacman-contrib:  sudo pacman -S pacman-contrib
#
# ============================================================

set -u

BOLD=$'\e[1m'
DIM=$'\e[2m'
RESET=$'\e[0m'

# Size of a folder, e.g. "1.2G" ("0" if missing).
size_of() {
	if [[ -e "$1" ]]; then
		sudo -n true 2>/dev/null && sudo du -sh "$1" 2>/dev/null | cut -f1 || du -sh "$1" 2>/dev/null | cut -f1
	else
		echo 0
	fi
}

# Asks "Clean <thing>? [y/N]" and runs the command on y.
step() {
	local title="$1" amount="$2"
	shift 2
	printf '\n%s  %s\n' "${BOLD}${title}${RESET}" "${DIM}${amount}${RESET}"
	read -rp "  Clean? [y/N] " answer
	if [[ "$answer" =~ ^[yYjJ]$ ]]; then
		"$@" && echo "  Done."
	else
		echo "  Skipped."
	fi
}

echo "${BOLD}Clean up${RESET}  ${DIM}free before: $(df -h --output=avail / | tail -1 | tr -d ' ')${RESET}"

if command -v paccache >/dev/null; then
	step "Package cache" "$(size_of /var/cache/pacman/pkg) in /var/cache/pacman/pkg" \
		sh -c 'sudo paccache -rk2 && sudo paccache -ruk0'
else
	printf '\n%s\n  %s\n' "${BOLD}Package cache${RESET}" "Needs pacman-contrib: sudo pacman -S pacman-contrib"
fi

[[ -d "$HOME/.cache/yay" ]] && step "AUR build cache" "$(size_of "$HOME/.cache/yay")" \
	sh -c 'rm -rf "$HOME/.cache/yay/"*'

orphans=$(pacman -Qdtq 2>/dev/null)
if [[ -n "$orphans" ]]; then
	step "Unused packages" "$(wc -l <<<"$orphans") packages: $(tr '\n' ' ' <<<"$orphans" | cut -c1-80)" \
		sh -c 'sudo pacman -Rns $(pacman -Qdtq)'
else
	printf '\n%s\n  %s\n' "${BOLD}Unused packages${RESET}" "None."
fi

step "System logs" "$(journalctl --disk-usage 2>/dev/null | grep -oE '[0-9.]+[KMGT]?B?' | tail -1)" \
	sudo journalctl --vacuum-time=2weeks

[[ -d "$HOME/.local/share/Trash" ]] && step "Trash" "$(size_of "$HOME/.local/share/Trash")" \
	sh -c 'rm -rf "$HOME/.local/share/Trash/files/"* "$HOME/.local/share/Trash/info/"*'

[[ -d "$HOME/.cache/thumbnails" ]] && step "Thumbnails" "$(size_of "$HOME/.cache/thumbnails")" \
	rm -rf "$HOME/.cache/thumbnails"

echo
echo "${BOLD}Free now:${RESET} $(df -h --output=avail / | tail -1 | tr -d ' ')"
echo
read -rp "${DIM}Press Enter to close${RESET}" _
