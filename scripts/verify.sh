#!/usr/bin/env bash
# Post-install sanity checks. Read-only; exits non-zero if something is missing.
set -uo pipefail

missing=0
ok=0

check_any() {
    local label="$1"; shift
    local c
    for c in "$@"; do
        if command -v "$c" >/dev/null 2>&1; then
            printf '  [ok]      %s (%s)\n' "$label" "$c"
            ok=$((ok + 1))
            return 0
        fi
    done
    printf '  [MISSING] %s (tried: %s)\n' "$label" "$*"
    missing=$((missing + 1))
    return 1
}

check_file() {
    if [ -e "$1" ]; then
        printf '  [ok]      %s\n' "$1"
        ok=$((ok + 1))
    else
        printf '  [MISSING] %s\n' "$1"
        missing=$((missing + 1))
    fi
}

# Check commands OR absolute executable paths.
check_exec() {
    local label="$1"; shift
    local c found=""
    for c in "$@"; do
        if command -v "$c" >/dev/null 2>&1; then
            found="$c"; break
        fi
        case "$c" in
            /*) if [ -x "$c" ]; then found="$c"; break; fi ;;
        esac
    done
    if [ -n "$found" ]; then
        printf '  [ok]      %s (%s)\n' "$label" "$found"
        ok=$((ok + 1))
        return 0
    fi
    printf '  [MISSING] %s (tried: %s)\n' "$label" "$*"
    missing=$((missing + 1))
    return 1
}

echo "== Desktop =="
check_any Hyprland hyprland Hyprland start-hyprland
check_any hyprctl hyprctl
check_any Quickshell qs quickshell
check_any hyprpaper hyprpaper
check_any hyprlock hyprlock
check_any hyprpicker hyprpicker
check_exec hyprpolkitagent hyprpolkitagent /usr/libexec/hyprpolkitagent

echo "== Tools =="
check_any Foot foot
check_any Fish fish
check_any Neovim nvim
check_any fastfetch fastfetch
check_any btop btop
check_any mpv mpv
check_any sox sox
check_any tesseract tesseract
check_any ImageMagick magick convert
check_any grim grim
check_any slurp slurp
check_any wf-recorder wf-recorder
check_any cliphist cliphist
check_any wl-copy wl-copy
check_any ydotool ydotool
check_any wtype wtype
check_any playerctl playerctl
check_any brightnessctl brightnessctl
check_any wlsunset wlsunset
check_any nmcli nmcli
check_any bluetoothctl bluetoothctl
check_any wpctl wpctl
check_any notify-send notify-send
check_any jq jq

echo "== Apps =="
check_any SDDM sddm
check_any Brave brave-browser-stable brave-browser brave
check_any Docker docker
check_any GitHub-CLI gh
check_any Obsidian obsidian
check_exec OpenCode opencode opencode-desktop /opt/OpenCode/ai.opencode
check_any LocalSend localsend localsend_app
check_any Hex hex
check_any Geph gephgui-wry geph5
check_exec Throne /opt/Throne/Throne throne
check_any ProtonVPN protonvpn proton-vpn-gtk-app || true
check_any Zed zed
check_any lua-language-server lua-language-server

echo "== User tools =="
check_exec cargo cargo "$HOME/.cargo/bin/cargo"
check_exec rustc rustc "$HOME/.cargo/bin/rustc"
check_exec go go /usr/local/go/bin/go
check_any node node
check_any npm npm
check_any corepack corepack
check_any pnpm pnpm
check_any yarn yarn
check_any just just
check_any monid monid
check_any browse browse
check_any hyprscreenshot hyprscreenshot
check_exec amane amane "$HOME/.cargo/bin/amane"

echo "== Configs =="
check_file "$HOME/.config/hypr/hyprland.lua"
check_file "$HOME/.config/quickshell/shell.qml"
check_file "$HOME/.config/quickshell/SettingsWindow.qml"
check_file "$HOME/.config/quickshell/views/CalendarView.qml"
check_file "$HOME/.config/apple-theme/set-preset.sh"
check_file "$HOME/.config/apple-theme/tokens.json"
check_file "$HOME/.local/bin/system-setup-update"
check_file "$HOME/.local/state/system-setup/repo-path"
check_file "$HOME/.config/foot/foot.ini"
check_file "$HOME/.config/nvim/init.lua"
check_file "$HOME/.config/zed/settings.json"
check_file "$HOME/.local/bin/lua-language-server"
check_file "$HOME/.local/bin/browse"
check_file "$HOME/.local/zed.app/bin/zed"
check_file "$HOME/Pictures/wallpapers/GreenHill.jpg"
check_file "/usr/local/bin/hyprscreenshot"
check_file "/etc/udev/rules.d/60-uinput-uaccess.rules"
check_file "/usr/share/sddm/themes/apple-clean/Main.qml"
check_file "/etc/sddm.conf.d/10-system-setup.conf"
check_file "/etc/systemd/system/display-manager.service"
check_file "$HOME/.local/share/fonts/SF Pro"
check_file "$HOME/.local/share/fonts/SF Mono"

if [ -x "$HOME/.config/quickshell/tools/doctor.sh" ]; then
    echo
    echo "== Quickshell doctor =="
    "$HOME/.config/quickshell/tools/doctor.sh" || true
fi

echo
echo "Summary: $ok checks passed, $missing missing."
[ "$missing" -eq 0 ]
