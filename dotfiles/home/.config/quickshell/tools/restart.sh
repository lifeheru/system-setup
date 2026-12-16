#!/bin/sh
# restart.sh  -  restart the island, making sure only ONE copy is running.
#
# Safe to run as many times as you like:
#   ~/.config/quickshell/tools/restart.sh
#
# It stops every running copy first (the program can be called `qs` or
# `quickshell`, so it stops both), waits a moment, then starts exactly one.

qs kill >/dev/null 2>&1
pkill -x qs 2>/dev/null
pkill -x quickshell 2>/dev/null
sleep 0.5

setsid qs >/dev/null 2>&1 &
sleep 2

# A QML error makes qs exit instead of showing the island. Report it rather
# than leaving the desktop with no shell and no explanation.
if ! qs ipc show >/dev/null 2>&1; then
    echo "restart.sh: Quickshell did not start. Check the QML files and the log in /run/user/$UID/quickshell/." >&2
    if command -v notify-send >/dev/null 2>&1; then
        notify-send "QuickShell failed to start" "Check the QML error log in /run/user/$UID/quickshell." 2>/dev/null || true
    fi
    exit 1
fi
