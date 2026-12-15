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
