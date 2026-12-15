#!/bin/sh
# set-wallpaper.sh <image>  -  set the desktop picture and remember it.
#
# Used by the island picker (WallpaperView.qml) and by hand:
#   ~/.config/quickshell/tools/set-wallpaper.sh ~/Pictures/wallpapers/x.jpg
#
# It does two things:
#   1. writes the path into hypr/hyprpaper.conf, so a logout keeps the picture
#   2. tells the running hyprpaper to show it right now

set -e

img="$1"
[ -n "$img" ] || { echo "usage: set-wallpaper.sh <image>" >&2; exit 1; }
[ -f "$img" ] || { echo "no such file: $img" >&2; exit 1; }

conf="$HOME/.config/hypr/hyprpaper.conf"
state="$HOME/.config/hypr/.wallpaper"
abs=$(realpath "$img")

# 1. Remember the choice in the config (hyprpaper 0.8 block format).
sed -i "s|^\(\s*\)path = .*|\1path = $abs|" "$conf"
printf '%s\n' "$abs" > "$state"

# 2. Show it now. An empty monitor name = every screen.
if pgrep -x hyprpaper >/dev/null 2>&1; then
    hyprctl hyprpaper wallpaper ", $abs, cover" >/dev/null 2>&1 || true
else
    hyprpaper >/dev/null 2>&1 &
fi
