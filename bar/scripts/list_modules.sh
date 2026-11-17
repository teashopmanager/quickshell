#!/usr/bin/env bash
#
# list_modules.sh
# ============================================================
#
# Purpose:
#     Lists the bar's modules with a short description, for
#     Control Menu › Style › Bar › Plugins.
#
# Usage:
#     list_modules.sh <modules folder>
#
# Output:
#     One line per folder that has a Module.qml:
#         <name><TAB><description>
#     The description is the first sentence of Module.qml's header: the
#     text right after the "-----" line of its /** */ comment (or, in an
#     old // header, the first comment block). A leading "<name>:" is left
#     out, so "mic: the default microphone." becomes "The default microphone".
#
# ============================================================

set -u

for dir in "${1:?modules folder}"/*/; do
	file="$dir/Module.qml"
	[[ -f "$file" ]] || continue
	name=$(basename "$dir")
	# The description: in a /** header, the lines after the "-----" rule up to
	# the first blank line; in an old // header, the first comment block.
	comment=$(awk '
		/^[[:space:]]*\/\*\*/ { block = 1; next }
		block && /^[[:space:]]*\*[[:space:]]*-{10,}/ { take = 1; next }
		block && take {
			line = $0
			sub(/^[[:space:]]*\*[[:space:]]?/, "", line)
			if (line ~ /^[[:space:]]*$/ || line ~ /\*\//) exit
			sub(/^[[:space:]]+/, "", line)
			text = text (text == "" ? "" : " ") line
			next
		}
		block && /\*\// { exit }
		!block && /^[[:space:]]*\/\// {
			sub(/^[[:space:]]*\/+[[:space:]]*/, "")
			if ($0 == "") { if (text != "") exit; next }
			text = text (text == "" ? "" : " ") $0
			next
		}
		!block && text != "" { exit }
		END { print text }
	' "$file")
	comment="${comment#"$name": }"
	# First sentence only: cut at the first ". ", but "e.g.", "i.e." and
	# "..." don't end a sentence (they are swapped for markers while cutting).
	comment="${comment//e.g. /@EG@ }"
	comment="${comment//i.e. /@IE@ }"
	comment="${comment//... /@DOTS@ }"
	comment="${comment%%. *}"
	comment="${comment//@EG@/e.g.}"
	comment="${comment//@IE@/i.e.}"
	comment="${comment//@DOTS@/...}"
	comment="${comment%.}"
	comment="${comment%:}"
	printf '%s\t%s\n' "$name" "${comment^}"
done
