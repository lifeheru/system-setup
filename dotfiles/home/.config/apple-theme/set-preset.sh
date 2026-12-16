#!/usr/bin/env bash
# Select a named desktop palette and regenerate every themed application.
set -Eeuo pipefail

HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
preset="${1:-}"

case "$preset" in
    skyglass|ariadne|catppuccin|everblush|everforest|gruvbox) ;;
    *)
        printf 'Usage: %s {skyglass|ariadne|catppuccin|everblush|everforest|gruvbox}\n' "$0" >&2
        exit 2
        ;;
esac

state_dir="$HOME/.local/state/apple-theme"
mkdir -p "$state_dir"
tmp="$state_dir/preset.tmp.$$"
printf '%s\n' "$preset" > "$tmp"
mv -f -- "$tmp" "$state_dir/preset"

"$HERE/apply.sh" --reload
printf 'Applied palette: %s\n' "$preset"
