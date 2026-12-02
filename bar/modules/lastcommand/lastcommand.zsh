# ============================================================
# lastcommand.zsh
# ------------------------------------------------------------
# Purpose: tells the bar's lastcommand plugin what your terminal runs:
# a line when a command starts and one when it ends (exit code, time).
#
# Install: add this line to ~/.zshrc (once):
#     source ~/.config/quickshell/bar/modules/lastcommand/lastcommand.zsh
#
# The file: ${XDG_RUNTIME_DIR:-/tmp}/qs-lastcommand (in memory, gone
# after a reboot), one line, tab separated:
#     running|<exit code>  <seconds>  <epoch>  <folder>  <command>
#
# NOTE: only writes; nothing runs in the background. Several terminals
# share the file: the last command to start or end wins.
# ============================================================

zmodload zsh/datetime
autoload -Uz add-zsh-hook

typeset -g _qs_lc_file="${XDG_RUNTIME_DIR:-/tmp}/qs-lastcommand"
typeset -g _qs_lc_cmd=""
typeset -gF _qs_lc_start=0

_qs_lc_preexec() {
	# Nothing to tell for an empty command line.
	[[ -z $1 ]] && return
	# Tabs and new lines would break the line format.
	_qs_lc_cmd="${1//[$'\t\n']/ }"
	_qs_lc_start=$EPOCHREALTIME
	print -r -- "running"$'\t'"0"$'\t'"$EPOCHSECONDS"$'\t'"$PWD"$'\t'"$_qs_lc_cmd" >| "$_qs_lc_file" 2>/dev/null
}

_qs_lc_precmd() {
	local code=$?
	[[ -z $_qs_lc_cmd ]] && return
	local -i secs=$(( EPOCHREALTIME - _qs_lc_start ))
	print -r -- "$code"$'\t'"$secs"$'\t'"$EPOCHSECONDS"$'\t'"$PWD"$'\t'"$_qs_lc_cmd" >| "$_qs_lc_file" 2>/dev/null
	_qs_lc_cmd=""
}

add-zsh-hook preexec _qs_lc_preexec
add-zsh-hook precmd _qs_lc_precmd
