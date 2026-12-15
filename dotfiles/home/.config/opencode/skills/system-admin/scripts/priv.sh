#!/bin/sh
# priv.sh  -  run exactly one command as root on this machine.
#
#   scripts/priv.sh apt-get install -y btop
#
# Order: passwordless sudo, then a polkit dialog (hyprpolkitagent), then a
# printed command for the user to run themselves. No password ever touches
# this script, its arguments, or the transcript.
#
# Exit codes: the command's own code; 126 polkit dismissed; 127 not found or
# not authorised; 2 bad usage; 1 no usable privilege path.

set -eu

if [ $# -eq 0 ]; then
    printf 'usage: %s <command> [args...]\n' "$0" >&2
    exit 2
fi

cmd=$(command -v -- "$1") || {
    printf 'priv: command not found: %s\n' "$1" >&2
    exit 127
}
shift

# 1. Passwordless sudo already configured.
if sudo -n true 2>/dev/null; then
    exec sudo -n -- "$cmd" "$@"
fi

# 2. Graphical polkit prompt through the running agent.
if pgrep -x hyprpolkitagent >/dev/null 2>&1; then
    printf 'priv: asking polkit - approve the dialog to run %s\n' "$cmd" >&2
    exec pkexec "$cmd" "$@"
fi

# 3. Hand it over.
printf 'priv: no passwordless sudo and no polkit agent.\n' >&2
printf 'Run this in your own terminal:\n  sudo %s' "$cmd" >&2
for arg in "$@"; do printf ' %s' "$arg" >&2; done
printf '\n' >&2
exit 1
