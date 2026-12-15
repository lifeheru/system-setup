#!/bin/sh
# screenshot.sh  -  take a screenshot: save it AND copy it to the clipboard.
#
#   screenshot.sh region [seconds]    drag a box on screen
#   screenshot.sh screen [seconds]    the monitor you're working on
#   screenshot.sh window [seconds]    the window that has focus
#
# [seconds] = wait that long first (handy to open a menu before it's captured).
#
# Pictures go to  ~/Pictures/Screenshots/screenshot-DATE-TIME.png
# and are copied to the clipboard, so you can paste them with Ctrl+V right away
# (they also show up in the island's clipboard history).
#
# Needs:  grim  (always)      slurp  (region)      wl-clipboard  (copying)
#         jq    (window, and picking the right monitor with two screens)
#         libnotify (notify-send, for the "saved" popup)
#   Debian: sudo apt install grim slurp wl-clipboard jq libnotify-bin

mode="${1:-region}"
delay="${2:-0}"

notify() {
    command -v notify-send >/dev/null 2>&1 && notify-send -a "Screenshot" "$1" "$2"
}

command -v grim >/dev/null 2>&1 || { notify "Can't take a screenshot" "grim is not installed"; exit 127; }

dir="${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
mkdir -p "$dir"
file="$dir/screenshot-$(date +%Y%m%d-%H%M%S)-$$.png"

# Optional wait (the island closes itself first when you use its buttons).
case "$delay" in ''|*[!0-9]*) delay=0 ;; esac
[ "$delay" -gt 0 ] && sleep "$delay"

case "$mode" in
    region)
        command -v slurp >/dev/null 2>&1 || { notify "Can't pick a region" "slurp is not installed"; exit 127; }
        geometry=$(slurp -d) || exit 0            # you pressed Escape: nothing to do
        grim -g "$geometry" "$file" || exit 1
        ;;

    screen)
        output=""
        if command -v jq >/dev/null 2>&1; then
            output=$(hyprctl -j monitors 2>/dev/null | jq -r '.[] | select(.focused) | .name' | head -n 1)
        fi
        if [ -n "$output" ]; then grim -o "$output" "$file" || exit 1
        else grim "$file" || exit 1; fi
        ;;

    window)
        command -v jq >/dev/null 2>&1 || { notify "Can't capture a window" "jq is not installed"; exit 127; }
        geometry=$(hyprctl -j activewindow 2>/dev/null \
            | jq -r 'select(.size != null) | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"')
        [ -n "$geometry" ] || { notify "No window to capture" "Click a window first"; exit 1; }
        grim -g "$geometry" "$file" || exit 1
        ;;

    *)
        echo "usage: screenshot.sh region|screen|window [seconds]" >&2
        exit 2
        ;;
esac

# Copy the picture itself to the clipboard.
command -v wl-copy >/dev/null 2>&1 && wl-copy --type image/png < "$file"

notify "Screenshot saved" "$file"
