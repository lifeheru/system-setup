#!/usr/bin/env bash
# Regenerate every themed config from tokens.json, then reload the session.
#
#   apply.sh            regenerate + reload Hyprland (safe, no visible restart)
#   apply.sh --reload   also restart the island (short flicker)
#   apply.sh --check    report drift without writing anything
#
# Edit tokens.json, never the generated files.

set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

reload=0
check=0
args=()
for arg in "$@"; do
    case "$arg" in
        --reload) reload=1 ;;
        --check)  check=1; args+=("$arg") ;;
        *)        args+=("$arg") ;;
    esac
done

python3 "$here/generate.py" "${args[@]}"

if (( check )); then
    exit $?
fi

# New font aliases only take effect after the cache is refreshed.
if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f >/dev/null 2>&1 || true
fi

# Hyprland rereads appearance.lua, the lock screen and env vars.
if command -v hyprctl >/dev/null 2>&1 && hyprctl version >/dev/null 2>&1; then
    hyprctl reload >/dev/null 2>&1 || true
fi

if (( reload )); then
    "$HOME/.config/quickshell/tools/restart.sh" >/dev/null 2>&1 || true
fi

echo "Applied. GTK, foot, Zed, Neovim and btop pick the new files up on next launch."
