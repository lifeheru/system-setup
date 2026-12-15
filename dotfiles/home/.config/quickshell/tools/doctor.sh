#!/bin/sh
# doctor.sh  -  checks which programs your setup can use, and tells you what to
# install for anything missing. Safe to run any time; it changes nothing.
#
#   ~/.config/quickshell/tools/doctor.sh

ok=0; missing=0

# check <command> <what it's for> <package on Arch> <package on Debian/Ubuntu>
check() {
    if command -v "$1" >/dev/null 2>&1; then
        printf '  [ok]       %-14s %s\n' "$1" "$2"
        ok=$((ok + 1))
    else
        printf '  [MISSING]  %-14s %s\n' "$1" "$2"
        printf '             install:  Arch: sudo pacman -S %s     Debian: sudo apt install %s\n' "$3" "$4"
        missing=$((missing + 1))
    fi
}

echo
echo "The basics"
check qs           "the island itself (Quickshell)"            quickshell       quickshell
check hyprctl      "talking to Hyprland"                       hyprland         hyprland
check hyprpaper    "the wallpaper"                             hyprpaper        hyprpaper
check hyprlock     "locking the screen"                        hyprlock         hyprlock

echo
echo "Control center"
check nmcli        "Wi-Fi manager (NetworkManager)"            networkmanager   network-manager
check bluetoothctl "Bluetooth (BlueZ)"                         bluez-utils      bluez
check brightnessctl "screen brightness slider"                 brightnessctl    brightnessctl
check wpctl        "volume keys (PipeWire)"                    wireplumber      wireplumber

echo
echo "Files window (Super + E)"
check python3      "folder listing and the Trash"              python         python3
check xdg-open     "opening files with their default app"      xdg-utils      xdg-utils
check xdg-user-dir "the Places list in the sidebar"            xdg-user-dirs  xdg-user-dirs
check lsblk        "removable drive discovery"                  util-linux      util-linux
check udisksctl    "mounting and safely ejecting USB drives"   udisks2         udisks2

echo
echo "Clipboard, screenshots, recording"
check cliphist     "clipboard history"                         cliphist         cliphist
check wl-copy      "copying (clipboard, screenshots)"          wl-clipboard     wl-clipboard
check grim         "screenshots"                               grim             grim
check slurp        "picking a region (screenshots, recording)" slurp            slurp
check wf-recorder  "screen recording"                          wf-recorder      wf-recorder
check jq           "window screenshots, two-monitor support"   jq               jq
check notify-send  "the 'saved' pop-ups"                       libnotify        libnotify-bin
check playerctl    "music play / pause keys"                   playerctl        playerctl

echo
if [ "$missing" -eq 0 ]; then
    echo "Everything is installed ($ok checked)."
else
    echo "$ok found, $missing missing. Only the feature next to each missing program is affected."
fi

echo
echo "Running right now"
if pgrep -x hyprpaper >/dev/null 2>&1; then echo "  [ok]       hyprpaper is running"; else echo "  [not running]  hyprpaper (wallpaper)"; fi
n=$(pgrep -xc qs 2>/dev/null); n=${n:-0}
if [ "$n" -eq 1 ]; then echo "  [ok]       exactly one island is running"
elif [ "$n" -eq 0 ]; then echo "  [not running]  the island: start it with tools/restart.sh"
else echo "  [PROBLEM]  $n islands are running: run tools/restart.sh to fix"; fi
if command -v hyprctl >/dev/null 2>&1; then
    m=$(hyprctl -j monitors 2>/dev/null | jq -r '.[].name' 2>/dev/null | tr '\n' ' ')
    [ -n "$m" ] && echo "  [info]     monitors: $m"
fi
echo
