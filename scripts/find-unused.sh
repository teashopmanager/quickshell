#!/usr/bin/env bash
# find-unused.sh
# ------------------------------------------------------------
# Lists files in the Quickshell config that no other file seems to use.
#
# HOW IT WORKS:
# - A .qml file counts as used when another file (not a comment line)
#   mentions its name as a type ("Name {", "Prefix.Name {"), a singleton
#   ("Name.something", "Prefix.Name"), a qmldir entry or a path
#   ("Name.qml").
# - A script or data file (.sh .py .lua .js .json) counts as used when
#   another file mentions its file name ("capture.sh").
#
# HOW TO MODIFY:
# - ADD A FOLDER TO SKIP: add it to SKIP_DIRS (folders that are read by
#   listing them, like themes/ or bar/styles/).
# - ADD A FILE TO SKIP: add it to SKIP_FILES (entry points like shell.qml).
#
# NOTE:
# - It only suggests: check a file before deleting it, and move it
#   outside ~/.config/quickshell instead of deleting at first.
# - bar/modules/*/Module.qml is skipped: BarModules loads them by
#   folder name, so no file names them.
#
# Usage: bash find-unused.sh [config folder]   (default ~/.config/quickshell)

set -euo pipefail

ROOT="${1:-$HOME/.config/quickshell}"
cd "$ROOT"

# Folders whose files are found by listing the folder, not by name.
SKIP_DIRS=(themes bar/styles terminal/styles wallpapers assets state greeter bar/modules)
# Entry points that nothing else names.
SKIP_FILES=(shell.qml greeter.qml scripts/find-unused.sh)

prune=()
for dir in "${SKIP_DIRS[@]}"; do
    prune+=(-path "./$dir" -prune -o)
done

# Every file that can mention another file.
mapfile -t SOURCES < <(find . "${prune[@]}" -type f \( -name '*.qml' -o -name 'qmldir' -o -name '*.js' -o -name '*.sh' -o -name '*.py' -o -name '*.lua' \) -print)
# Also look inside the skipped bar modules, since they use other files.
mapfile -t -O "${#SOURCES[@]}" SOURCES < <(find ./bar/modules -type f -name '*.qml' 2>/dev/null)

# Files to check.
mapfile -t CANDIDATES < <(find . "${prune[@]}" -type f \( -name '*.qml' -o -name '*.sh' -o -name '*.py' -o -name '*.lua' -o -name '*.js' -o -name '*.json' \) -print | sort)

# Prints matching lines in other files, without comment lines.
mentions() {
    local self="$1" pattern="$2" file
    for file in "${SOURCES[@]}"; do
        [ "$file" = "$self" ] && continue
        grep -HnE -- "$pattern" "$file" 2>/dev/null || true
    done | grep -vE '^[^:]+:[0-9]+:[[:space:]]*(//|\*|/\*|#)' || true
}

unused=0
for file in "${CANDIDATES[@]}"; do
    base="$(basename "$file")"
    skip=0
    for name in "${SKIP_FILES[@]}"; do [ "./$name" = "$file" ] && skip=1; done
    [ "$skip" = 1 ] && continue

    if [[ "$base" == *.qml ]]; then
        name="${base%.qml}"
        pattern="(^|[^A-Za-z0-9_])${name}([[:space:]]*\{|\.|[[:space:]]+[0-9])|\.${name}([^A-Za-z0-9_]|$)|${name}\.qml"
    else
        pattern="${base//./\\.}"
    fi

    if [ -z "$(mentions "$file" "$pattern")" ]; then
        echo "  ${file#./}"
        unused=$((unused + 1))
    fi
done

echo
if [ "$unused" = 0 ]; then
    echo "Every file is used by another file."
else
    echo "$unused file(s) that nothing else seems to use (check before deleting)."
fi
