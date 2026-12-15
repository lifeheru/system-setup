#!/usr/bin/env python3
"""WCAG contrast audit for the palette in tokens.json.

Checks every text/background pair the generated apps actually use. Apple's
floor is 4.5:1 for body text, 3:1 for large/bold text; this script applies
4.5:1 to all text (the stricter rule in the apple-design skill).

    python3 apple-theme/contrast.py
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

FLOOR = 4.5


def channel(v: float) -> float:
    v /= 255
    return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4


def luminance(hex_colour: str) -> float:
    h = hex_colour.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)


def ratio(fg: str, bg: str) -> float:
    a, b = luminance(fg), luminance(bg)
    hi, lo = max(a, b), min(a, b)
    return (hi + 0.05) / (lo + 0.05)


PAIRS = [
    # (mode, foreground token, background token, what it is)
    ("dark", "textPrimary", "bg", "primary text on the desktop background"),
    ("dark", "textPrimary", "surface", "primary text on a card"),
    ("dark", "textPrimary", "surfaceAlt", "primary text on a raised control"),
    ("dark", "textSecondary", "surface", "secondary text on a card"),
    ("dark", "textSecondary", "surfaceAlt", "secondary text on a raised control"),
    ("dark", "textSecondary", "surfaceRaised", "secondary text on the island"),
    ("dark", "accentText", "accentFill", "white label on a filled button"),
    ("dark", "accentText", "accentHover", "white label on a hovered filled button"),
    ("dark", "accentReadable", "surface", "blue text / link on a card"),
    ("dark", "success", "surface", "success message"),
    ("dark", "warning", "surface", "warning message"),
    ("dark", "danger", "surface", "error message"),
    ("dark", "dangerText", "surfaceAlt", "destructive label on a normal button"),
    ("dark", "accentText", "dangerFill", "white label on a destructive button"),
    ("light", "textPrimary", "bg", "primary text on the desktop background"),
    ("light", "textPrimary", "surface", "primary text on a card"),
    ("light", "textPrimary", "surfaceAlt", "primary text on a raised control"),
    ("light", "textSecondary", "surface", "secondary text on a card"),
    ("light", "textSecondary", "surfaceAlt", "secondary text on a raised control"),
    ("light", "textSecondary", "surfaceRaised", "secondary text on the island"),
    ("light", "accentText", "accentFill", "white label on a filled button"),
    ("light", "accentText", "accentHover", "white label on a hovered filled button"),
    ("light", "accentReadable", "surface", "blue text / link on a card"),
    ("light", "success", "surface", "success message"),
    ("light", "warning", "surface", "warning message"),
    ("light", "danger", "surface", "error message"),
    ("light", "dangerText", "surfaceAlt", "destructive label on a normal button"),
    ("light", "accentText", "dangerFill", "white label on a destructive button"),
]


def main() -> int:
    tokens = json.loads((Path(__file__).with_name("tokens.json")).read_text(encoding="utf-8"))
    failures = 0
    for mode, fg_key, bg_key, label in PAIRS:
        fg = tokens[mode][fg_key]
        bg = tokens[mode][bg_key]
        value = ratio(fg, bg)
        ok = value >= FLOOR
        failures += not ok
        print(f"{'OK  ' if ok else 'FAIL'} {value:5.2f}:1  {mode:5}  {fg} on {bg}  ({label})")

    if failures:
        print(f"\n{failures} pair(s) below {FLOOR}:1", file=sys.stderr)
        return 1
    print(f"\nAll {len(PAIRS)} pairs reach {FLOOR}:1.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
