#!/usr/bin/env bash
# ============================================================
# focused_project.sh
# ------------------------------------------------------------
# Purpose: the git project of the focused window, for BarProject.qml
# (the project, github, todos and worktime plugins).
#
# Usage:
#     focused_project.sh [workTree|gitDir ...]
#   Each argument is a repo whose history is in its own folder (like
#   qsgit: "~/.config/quickshell|~/.shell-git"); others are found by
#   their .git folder.
#
# Output (one line, tab separated), nothing when not in a git repo:
#     root  name  branch  changed  ahead  behind  gitDir  folder
#   gitDir is "" for a normal repo. folder is where the window is.
#
# How: the focused window's process (hyprctl), then its newest child
# again and again (kitty -> zsh -> nvim), and that process's folder.
#
# VS Code (code, code-oss, VSCodium) keeps its project inside, not as a
# process folder: there the folder comes from VS Code's own
# globalStorage/storage.json (its open windows), matched against the
# window title.
#
# NOTE: in a kitty with several tabs the newest shell wins, which is
# usually the one you just used.
# ============================================================
set -u

window=$(hyprctl activewindow -j 2>/dev/null)
pid=$(printf '%s' "$window" | sed -n 's/^[[:space:]]*"pid": *\([0-9][0-9]*\).*/\1/p' | head -n1)
class=$(printf '%s' "$window" | sed -n 's/^[[:space:]]*"class": *"\([^"]*\)".*/\1/p' | head -n1)
[ -n "${pid:-}" ] || exit 0

# VS Code's folder for its focused window: the open window whose folder
# name is in the title, else the last active one. Prints nothing if unsure.
vscode_folder() {
	local config
	case "$1" in
	code | Code | code-url-handler) config="$HOME/.config/Code" ;;
	code-oss | Code\ -\ OSS) config="$HOME/.config/Code - OSS" ;;
	codium | VSCodium) config="$HOME/.config/VSCodium" ;;
	*) return 1 ;;
	esac
	python3 - "$config/User/globalStorage/storage.json" "$2" <<'PY' 2>/dev/null
import json, sys, urllib.parse
try:
    state = json.load(open(sys.argv[1])).get("windowsState", {})
except Exception:
    sys.exit(0)
title = sys.argv[2]
windows = [state.get("lastActiveWindow") or {}] + list(state.get("openedWindows") or [])
folders = []
for w in windows:
    uri = w.get("folder") or ""
    if uri.startswith("file://"):
        path = urllib.parse.unquote(uri[7:]).rstrip("/")
        if path not in folders:
            folders.append(path)
# Title parts: "main.py - dh2642-pinpoint - Visual Studio Code".
parts = [p.strip() for p in title.replace("\u2014", " - ").split(" - ")]
for path in folders:
    if path.rsplit("/", 1)[-1] in parts:
        print(path)
        sys.exit(0)
# One VS Code window: no doubt which folder it is.
if len(folders) == 1:
    print(folders[0])
PY
}

dir=""
if [ -n "$class" ]; then
	title=$(printf '%s' "$window" | sed -n 's/^[[:space:]]*"title": *"\(.*\)",$/\1/p' | head -n1)
	dir=$(vscode_folder "$class" "$title") || dir=""
fi

# Walk down to the newest child process, remembering the way.
chain=("$pid")
for _ in 1 2 3 4 5 6 7 8; do
	child=$(pgrep -n -P "$pid" 2>/dev/null) || break
	[ -n "$child" ] || break
	pid=$child
	chain+=("$pid")
done

# The deepest process whose folder can still be read (one may have just
# ended). Skipped when VS Code already gave the folder.
for ((i = ${#chain[@]} - 1; i >= 0; i--)); do
	[ -n "$dir" ] && break
	dir=$(readlink "/proc/${chain[i]}/cwd" 2>/dev/null) && [ -d "$dir" ] && break
	dir=""
done
[ -n "$dir" ] || exit 0

expand() {
	case "$1" in
	"~"*) printf '%s' "$HOME${1#\~}" ;;
	*) printf '%s' "$1" ;;
	esac
}

# A repo with its history elsewhere, if the folder is inside one.
root=""
gitdir=""
for pair in "$@"; do
	tree=$(expand "${pair%%|*}")
	gdir=$(expand "${pair#*|}")
	case "$dir/" in
	"$tree"/*)
		root=$tree
		gitdir=$gdir
		break
		;;
	esac
done

if [ -n "$gitdir" ]; then
	status=$(cd "$dir" && git --git-dir="$gitdir" --work-tree="$root" status --porcelain=v2 --branch 2>/dev/null) || exit 0
else
	root=$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null) || exit 0
	status=$(git -C "$dir" status --porcelain=v2 --branch 2>/dev/null) || exit 0
fi

printf '%s\n' "$status" | awk -v root="$root" -v gitdir="$gitdir" -v dir="$dir" '
	/^# branch.head / { branch = $3 }
	/^# branch.ab / { ahead = substr($3, 2); behind = substr($4, 2) }
	/^[^#]/ { changed++ }
	END {
		n = split(root, parts, "/")
		printf "%s\t%s\t%s\t%d\t%d\t%d\t%s\t%s\n", root, parts[n], branch, changed, ahead, behind, gitdir, dir
	}'
