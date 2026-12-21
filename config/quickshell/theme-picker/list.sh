#!/usr/bin/env bash
cur=$(cat "$HOME/.cache/current_wallpaper" 2>/dev/null || true)
printf 'CUR	%s
' "$cur"
find -L "$HOME/Pictures/Wallpapers" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) | sort
