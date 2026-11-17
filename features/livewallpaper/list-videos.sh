#!/usr/bin/env bash
# Lists the live wallpapers and makes a thumbnail for each one.
#
# Prints one line per video: <video path><TAB><thumbnail path>
# (the thumbnail path is empty when ffmpeg is missing).
#
# HOW TO MODIFY:
# - OTHER FILE TYPES: add them to the find line.
# - BIGGER THUMBNAILS: change scale=320.

dir="$HOME/.config/quickshell/wallpapers/live"
cache="$HOME/.cache/quickshell/live-thumbs"
mkdir -p "$dir" "$cache"

find "$dir" -maxdepth 1 -type f \( -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.mov' \) | sort |
    while IFS= read -r video; do
        thumb="$cache/$(basename "$video").jpg"
        if [ ! -f "$thumb" ] && command -v ffmpeg >/dev/null; then
            # A frame one second in (the first frame is often black).
            ffmpeg -loglevel error -y -ss 1 -i "$video" -frames:v 1 -vf scale=320:-1 "$thumb" </dev/null ||
                ffmpeg -loglevel error -y -i "$video" -frames:v 1 -vf scale=320:-1 "$thumb" </dev/null || true
        fi
        [ -f "$thumb" ] || thumb=""
        printf '%s\t%s\n' "$video" "$thumb"
    done
