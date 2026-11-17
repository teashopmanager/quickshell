#!/usr/bin/env bash
#
# battery.sh
# ============================================================
#
# Purpose:
#     Battery status, power profile and charge limit for
#     Control Menu › Setup › Power › Battery.
#
# Usage:
#     battery.sh status            Prints everything as JSON (see status())
#     battery.sh profile <name>    power-saver | balanced | performance
#     battery.sh limit <value>     100 (full) | adaptive | a percent, e.g. 80
#
#     Every change prints the status again, so the menu updates at once.
#
# Note:
#     Power profiles need power-profiles-daemon (powerprofilesctl).
#     The charge limit needs a battery with charge_control_end_threshold
#     and this sudoers rule (/etc/sudoers.d/20-battery-limit):
#         <user> ALL=(root) NOPASSWD: /usr/bin/tee /sys/class/power_supply/BAT*/charge_control_end_threshold, /usr/bin/tee /sys/class/power_supply/BAT*/charge_types
#     Dell (charge_types): a percent needs "Custom", 100 is "Standard" and
#     adaptive is Dell's own "Adaptive" mode (learns how you charge).
#
# ============================================================

set -u

# Where the batteries are (only changed for testing).
POWER_SUPPLY="${POWER_SUPPLY:-/sys/class/power_supply}"

# The first battery, e.g. /sys/class/power_supply/BAT0.
battery_path() {
	local bat
	for bat in "$POWER_SUPPLY"/BAT*; do
		[[ -d "$bat" ]] && echo "$bat" && return 0
	done
	return 1
}

# Prints a file's content, or the fallback when it is missing.
read_or() {
	[[ -r "$1" ]] && cat "$1" || echo "$2"
}

# Writes a value to a battery file as root (needs the sudoers rule above).
battery_write() {
	echo "$2" | sudo -n tee "$1" >/dev/null || {
		echo "Not allowed to change $1 - add the sudoers rule from battery.sh" >&2
		return 1
	}
}

# Prints a JSON array of strings from words, e.g. ["a","b"].
json_list() {
	local first=1
	printf '['
	for word in "$@"; do
		[[ $first == 1 ]] || printf ','
		printf '"%s"' "$word"
		first=0
	done
	printf ']'
}

status() {
	local bat capacity state health limit limit_ok charge_type charge_types profile profiles
	bat=$(battery_path) || bat=""

	capacity=$(read_or "$bat/capacity" 0)
	state=$(read_or "$bat/status" "Unknown")
	# Health: what the battery holds now compared with when it was new.
	local full design
	full=$(read_or "$bat/energy_full" "$(read_or "$bat/charge_full" 0)")
	design=$(read_or "$bat/energy_full_design" "$(read_or "$bat/charge_full_design" 0)")
	health=0
	[[ "$design" -gt 0 ]] && health=$((full * 100 / design))

	limit_ok=false
	limit=100
	if [[ -f "$bat/charge_control_end_threshold" ]]; then
		limit_ok=true
		limit=$(cat "$bat/charge_control_end_threshold")
	fi
	# charge_types looks like "Standard [Custom] Adaptive": [ ] marks the current one.
	charge_type=""
	charge_types=()
	if [[ -f "$bat/charge_types" ]]; then
		for word in $(cat "$bat/charge_types"); do
			if [[ "$word" == \[*\] ]]; then
				word=${word#[}
				word=${word%]}
				charge_type=$word
			fi
			charge_types+=("$word")
		done
	fi

	profile=$(powerprofilesctl get 2>/dev/null || echo "")
	# "  performance:" / "* balanced:" lines from powerprofilesctl list.
	mapfile -t profiles < <(powerprofilesctl list 2>/dev/null | sed -n 's/^[* ]*\([a-z-]*\):$/\1/p')

	printf '{"capacity":%s,"state":"%s","health":%s,"limitAvailable":%s,"limit":%s,"chargeType":"%s","chargeTypes":%s,"profile":"%s","profiles":%s}\n' \
		"$capacity" "$state" "$health" "$limit_ok" "$limit" "$charge_type" \
		"$(json_list "${charge_types[@]+"${charge_types[@]}"}")" "$profile" \
		"$(json_list "${profiles[@]+"${profiles[@]}"}")"
}

set_profile() {
	[[ "${1:-}" =~ ^(power-saver|balanced|performance)$ ]] || { echo "Profile: power-saver, balanced or performance" >&2; return 2; }
	powerprofilesctl set "$1" || { echo "Could not set the $1 profile" >&2; return 1; }
}

set_limit() {
	local value="${1:-}" bat
	bat=$(battery_path) || { echo "No battery found" >&2; return 1; }
	[[ -f "$bat/charge_control_end_threshold" ]] || { echo "This battery has no charge limit" >&2; return 1; }

	if [[ "$value" == "adaptive" ]]; then
		[[ -f "$bat/charge_types" ]] || { echo "This battery has no Adaptive mode" >&2; return 1; }
		battery_write "$bat/charge_types" Adaptive
	elif [[ "$value" == "100" ]]; then
		battery_write "$bat/charge_control_end_threshold" 100 || return 1
		# Dell: back to normal charging.
		[[ -f "$bat/charge_types" ]] && battery_write "$bat/charge_types" Standard
	elif [[ "$value" =~ ^[0-9]+$ ]] && ((value >= 50 && value < 100)); then
		# Dell: thresholds only apply in Custom mode.
		[[ -f "$bat/charge_types" ]] && { battery_write "$bat/charge_types" Custom || return 1; }
		battery_write "$bat/charge_control_end_threshold" "$value"
	else
		echo "Limit: 100, adaptive or a percent from 50 to 99" >&2
		return 2
	fi
}

case "${1:-}" in
status) status ;;
profile) set_profile "${2:-}" && status ;;
limit) set_limit "${2:-}" && status ;;
*)
	echo "Usage: battery.sh status | profile <power-saver|balanced|performance> | limit <100|adaptive|percent>" >&2
	exit 2
	;;
esac
