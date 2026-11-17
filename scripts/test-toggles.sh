#!/usr/bin/env bash
# test-toggles.sh
# ------------------------------------------------------------
# Checks every toggle in Control Menu › Trigger › Toggle: switches it,
# checks that its state changed, switches it back and checks that it
# is as before. Prints PASS or FAIL per toggle.
#
# Usage:
#     bash test-toggles.sh              all toggles except Airplane mode
#     bash test-toggles.sh --all        also Airplane mode (Wi-Fi drops for a moment)
#     bash test-toggles.sh nightlight   only the toggles you name
#
# HOW TO MODIFY:
# - ADD A TOGGLE: it is picked up by itself from "toggles.sh status"
#   (Hyprland ones too); add it to SKIP to leave it out.
# - Change the wait after each switch with WAIT (seconds).
#
# NOTE:
# - Every toggle ends as it started, also when it fails.
# - Top Bar hides the bar for a moment, Idle actions restarts hypridle.
# - Needs python3 (to read the JSON from toggles.sh).

set -u

TOGGLES="${TOGGLES:-$HOME/.config/quickshell/features/controlmenu/modules/toggle/toggles.sh}"
WAIT="${WAIT:-1}"
SKIP=(airplane)

[[ -f "$TOGGLES" ]] || { echo "toggles.sh not found: $TOGGLES" >&2; exit 1; }

only=()
for arg in "$@"; do
	case "$arg" in
	--all) SKIP=() ;;
	*) only+=("$arg") ;;
	esac
done

# Prints the state of one toggle: true, false or missing.
# name: "nightlight", or "hyprland.gaps" for a Hyprland toggle.
state() {
	bash "$TOGGLES" status 2>/dev/null | python3 -c '
import json, sys
try:
    value = json.load(sys.stdin)
except ValueError:
    print("badjson"); sys.exit()
for part in sys.argv[1].split("."):
    value = value.get(part) if isinstance(value, dict) else None
print({True: "true", False: "false"}.get(value, "missing"))' "$1"
}

# Switches one toggle; prints the error text if it fails.
switch() {
	local out
	if [[ "$1" == hyprland.* ]]; then
		out=$(bash "$TOGGLES" toggle hyprland "${1#hyprland.}" 2>&1 >/dev/null)
	else
		out=$(bash "$TOGGLES" toggle "$1" 2>&1 >/dev/null)
	fi
	sleep "$WAIT"
	[[ -n "$out" ]] && echo "$out"
}

# Every toggle name from the status JSON (Hyprland ones as hyprland.<name>).
names() {
	bash "$TOGGLES" status 2>/dev/null | python3 -c '
import json, sys
data = json.load(sys.stdin)
for key, value in data.items():
    if isinstance(value, bool):
        print(key)
    elif key == "hyprland" and isinstance(value, dict):
        for name in value:
            print("hyprland." + name)'
}

if ((${#only[@]})); then
	list=("${only[@]}")
else
	mapfile -t list < <(names)
fi
[[ ${#list[@]} -gt 0 ]] || { echo "toggles.sh status gave no toggles (is it valid JSON?)" >&2; exit 1; }

pass=0
fail=0
printf '%-28s %-6s %s\n' "TOGGLE" "RESULT" "DETAILS"
for name in "${list[@]}"; do
	skip=0
	for s in "${SKIP[@]+"${SKIP[@]}"}"; do [[ "$name" == "$s" ]] && skip=1; done
	if ((skip)); then
		printf '%-28s %-6s %s\n' "$name" "SKIP" "use --all to test it"
		continue
	fi

	before=$(state "$name")
	if [[ "$before" != "true" && "$before" != "false" ]]; then
		printf '%-28s %-6s %s\n' "$name" "FAIL" "status says: $before"
		fail=$((fail + 1))
		continue
	fi
	error1=$(switch "$name")
	middle=$(state "$name")
	error2=$(switch "$name")
	after=$(state "$name")

	# Put it back if it did not come back by itself.
	[[ "$after" != "$before" && "$after" == "$middle" ]] && switch "$name" >/dev/null

	if [[ "$middle" != "$before" && "$after" == "$before" ]]; then
		printf '%-28s %-6s %s\n' "$name" "PASS" "$before -> $middle -> $after"
		pass=$((pass + 1))
	else
		why="$before -> $middle -> $after"
		[[ "$middle" == "$before" ]] && why="$why (did not change)"
		error="${error1:-$error2}"
		[[ -n "$error" ]] && why="$why: $(echo "$error" | tr '\n' ' ')"
		printf '%-28s %-6s %s\n' "$name" "FAIL" "$why"
		fail=$((fail + 1))
	fi
done

echo
echo "$pass passed, $fail failed."
[[ $fail -eq 0 ]]
