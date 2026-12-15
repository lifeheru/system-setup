#!/usr/bin/env python3
"""Emit relative wheel events through /dev/uinput (ydotool has no wheel cmd).

usage: wheel.py N     (positive = scroll down, negative = up)
"""
import sys

def main() -> int:
    try:
        n = int(sys.argv[1])
    except (IndexError, ValueError):
        print("usage: wheel.py N", file=sys.stderr)
        return 2

    try:
        from evdev import UInput, ecodes as e
    except ImportError:
        print("python-evdev not installed (apt install python3-evdev)", file=sys.stderr)
        return 3

    try:
        with UInput(name="desktop-scroll", events={e.EV_REL: [e.REL_WHEEL]}) as ui:
            ui.write(e.EV_REL, e.REL_WHEEL, n)
            ui.syn()
    except PermissionError:
        print("no write access to /dev/uinput — run: scripts/desktop doctor", file=sys.stderr)
        return 4
    return 0

if __name__ == "__main__":
    sys.exit(main())
