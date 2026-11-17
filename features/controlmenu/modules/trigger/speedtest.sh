#!/usr/bin/env bash
#
# speedtest.sh
# ============================================================
#
# Purpose:
#     Network and disk speed tests for Control Menu › Trigger › Speedtest.
#     Runs in a terminal, so you can follow the test.
#
# Usage:
#     speedtest.sh network   Download, upload and ping (speedtest-cli)
#     speedtest.sh disk      Write and read speed of the disk with your home
#
# Customization (environment variables):
#     DISK_TEST_SIZE   default: 1024 (MiB written and read back)
#
# Note:
#     network needs speedtest-cli:  sudo pacman -S speedtest-cli
#     (Ookla's "speedtest" is used instead if it is installed.)
#     disk writes a temporary file in ~/.cache and removes it after.
#     It bypasses the cache (direct I/O), so the numbers are the disk's own.
#
# ============================================================

set -u

DISK_TEST_SIZE="${DISK_TEST_SIZE:-1024}"
BOLD=$'\e[1m'
DIM=$'\e[2m'
RESET=$'\e[0m'

# Keeps the terminal open until Enter is pressed.
finish() {
	echo
	read -rp "${DIM}Press Enter to close${RESET}" _
}

network() {
	echo "${BOLD}Network speed${RESET}"
	echo
	if command -v speedtest >/dev/null; then
		speedtest
	elif command -v speedtest-cli >/dev/null; then
		speedtest-cli --secure
	else
		echo "speedtest-cli is not installed:"
		echo "    sudo pacman -S speedtest-cli"
	fi
}

# Prints the speed from dd's last line, e.g. "1.2 GB/s".
dd_speed() {
	tr '\r' '\n' | grep -E 'copied' | tail -1 | awk -F', ' '{print $NF}'
}

disk() {
	local dir="${XDG_CACHE_HOME:-$HOME/.cache}"
	local file="$dir/quickshell-disk-test.tmp"
	local free
	mkdir -p "$dir"
	# Removes the test file even if the test is stopped (Ctrl+C).
	trap "rm -f '$file'" EXIT

	echo "${BOLD}Disk speed${RESET}  ${DIM}$(df -h --output=source "$dir" | tail -1) · ${DISK_TEST_SIZE} MiB${RESET}"
	echo

	free=$(df -m --output=avail "$dir" | tail -1 | tr -d ' ')
	if ((free < DISK_TEST_SIZE * 2)); then
		echo "Not enough free space for the test (${free} MiB free)."
		return
	fi

	echo "Writing..."
	write=$(dd if=/dev/zero of="$file" bs=1M count="$DISK_TEST_SIZE" oflag=direct conv=fsync 2>&1 | dd_speed)
	echo "Reading..."
	read_=$(dd if="$file" of=/dev/null bs=1M iflag=direct 2>&1 | dd_speed)
	rm -f "$file"

	echo
	printf '  %-8s %s\n' "Write" "${BOLD}${write:-?}${RESET}"
	printf '  %-8s %s\n' "Read" "${BOLD}${read_:-?}${RESET}"
}

case "${1:-}" in
network) network ;;
disk) disk ;;
*)
	echo "Usage: speedtest.sh network | disk" >&2
	exit 2
	;;
esac
finish
