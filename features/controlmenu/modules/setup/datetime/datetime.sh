#!/usr/bin/env bash
#
# datetime.sh
# ============================================================
#
# Purpose:
#     Reads and changes the system timezone and automatic time
#     for Control Menu › Setup › System › Date & Time.
#
# Usage:
#     datetime.sh status            {"timezone":"Europe/Stockholm","ntp":true}
#     datetime.sh list              Every timezone, one per line
#     datetime.sh timezone <zone>   Sets the timezone, then restarts
#                                   Quickshell so the bar clock follows
#     datetime.sh ntp on|off        Automatic time (network time sync)
#
# Note:
#     Changing the timezone and NTP needs root. This sudoers rule
#     (sudo visudo -f /etc/sudoers.d/30-datetime) allows exactly that:
#         <user> ALL=(root) NOPASSWD: /usr/bin/timedatectl set-timezone *, /usr/bin/timedatectl set-ntp *
#     The restart is needed because a running program keeps the
#     timezone it started with.
#
# ============================================================

set -u

case "${1:-}" in
status)
	zone=$(timedatectl show -p Timezone --value 2>/dev/null)
	ntp=$(timedatectl show -p NTP --value 2>/dev/null)
	printf '{"timezone":"%s","ntp":%s}\n' "$zone" "$([[ "$ntp" == "yes" ]] && echo true || echo false)"
	;;
list)
	timedatectl list-timezones
	;;
timezone)
	zone="${2:-}"
	# Only names timedatectl knows, e.g. Europe/Stockholm.
	if ! timedatectl list-timezones | grep -qxF "$zone"; then
		echo "Unknown timezone: $zone" >&2
		exit 2
	fi
	sudo -n timedatectl set-timezone "$zone" || { echo "Not allowed - see the sudoers rule in datetime.sh" >&2; exit 1; }
	# Restart Quickshell in the background, so the clock uses the new timezone.
	setsid -f sh -c 'sleep 0.5; qs kill; sleep 0.5; qs -d' >/dev/null 2>&1
	;;
ntp)
	case "${2:-}" in
	on) sudo -n timedatectl set-ntp true ;;
	off) sudo -n timedatectl set-ntp false ;;
	*) echo "Usage: datetime.sh ntp on|off" >&2; exit 2 ;;
	esac
	;;
*)
	echo "Usage: datetime.sh status | list | timezone <zone> | ntp on|off" >&2
	exit 2
	;;
esac
