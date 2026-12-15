#!/bin/sh
# record.sh  -  screen recording for the island (uses wf-recorder).
#
#   record.sh start screen|region audio|noaudio
#   record.sh stop
#
# Needs:  wf-recorder           (always)
#         slurp                 (only to pick a region)
#         pactl (pipewire-pulse) for "system audio", jq to record the focused
#         monitor on multi-monitor setups, notify-send for the "saved" popup.
#   Debian: sudo apt install wf-recorder slurp jq libnotify-bin
#
# Videos go to ~/Videos/Recordings/recording-DATE-TIME.mp4
#
# Stopping sends wf-recorder a SIGINT (Ctrl+C), which is what makes it finish
# the file properly. Killing it any other way can leave a broken video.

notify() {
    command -v notify-send >/dev/null 2>&1 && notify-send -a "Screen recording" "$1" "$2"
}

case "$1" in
    stop)
        pkill -x slurp          # cancels a region selection in progress
        if pkill -INT -x wf-recorder; then
            # Give it up to 5 s to finish the file; if it's stuck, ask harder.
            i=0
            while pgrep -x wf-recorder >/dev/null && [ "$i" -lt 10 ]; do
                sleep 0.5
                i=$((i + 1))
            done
            pgrep -x wf-recorder >/dev/null && pkill -TERM -x wf-recorder
        fi
        exit 0
        ;;
    start) ;;
    *)
        echo "usage: record.sh start screen|region audio|noaudio | record.sh stop" >&2
        exit 2
        ;;
esac

mode="${2:-screen}"
audio="${3:-noaudio}"

if ! command -v wf-recorder >/dev/null 2>&1; then
    notify "Can't record" "wf-recorder is not installed"
    exit 127
fi

# Already recording? Do nothing.
pgrep -x wf-recorder >/dev/null && exit 0

dir="${XDG_VIDEOS_DIR:-$HOME/Videos}/Recordings"
mkdir -p "$dir"
file="$dir/recording-$(date +%Y%m%d-%H%M%S).mp4"

# Build the argument list for wf-recorder.
set -- -f "$file"

if [ "$mode" = "region" ]; then
    if ! command -v slurp >/dev/null 2>&1; then
        notify "Can't record a region" "slurp is not installed"
        exit 127
    fi
    geometry=$(slurp) || exit 0         # you pressed Escape: nothing to do
    set -- "$@" -g "$geometry"
else
    # With several monitors, record the one that has focus.
    if command -v jq >/dev/null 2>&1; then
        output=$(hyprctl -j monitors 2>/dev/null | jq -r '.[] | select(.focused) | .name' | head -n 1)
        [ -n "$output" ] && set -- "$@" -o "$output"
    fi
fi

if [ "$audio" = "audio" ]; then
    # "System audio" = whatever is playing through your default output.
    sink=$(pactl get-default-sink 2>/dev/null)
    [ -n "$sink" ] && set -- "$@" "--audio=${sink}.monitor"
fi

wf-recorder "$@"

# A clean stop leaves a real file behind.
if [ -s "$file" ]; then
    notify "Recording saved" "$file"
fi
