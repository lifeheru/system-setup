#!/usr/bin/env bash
# Reproduce the Hyprland + Quickshell desktop setup on Debian testing (forky/sid)
# or Arch Linux.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
export REPO_DIR="$SCRIPT_DIR"

DRY_RUN=0
SKIP_PACKAGES=0
SKIP_APPS=0
SKIP_USERLAND=0
SKIP_DESKTOP=0

usage() {
    cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Installs the full desktop setup (packages, third-party apps, user tools,
dotfiles, wallpapers, system files and services) on Debian testing (forky/sid)
or Arch Linux.

Options:
  --dry-run         Show what would be done without changing anything.
  --skip-packages   Skip native distro packages (Debian apt / Arch pacman).
  --skip-apps       Skip third-party apps (repos, .deb, Flatpak, AUR).
  --skip-userland   Skip user-level tools (Rust, Go, Zed, LuaLS, monid, ...).
  --skip-desktop    Skip dotfiles, wallpapers, system files and services.
  -h, --help        Show this help.

Run as your normal user, not root. The script calls sudo where needed.
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run)       DRY_RUN=1 ;;
        --skip-packages) SKIP_PACKAGES=1 ;;
        --skip-apps)     SKIP_APPS=1 ;;
        --skip-userland) SKIP_USERLAND=1 ;;
        --skip-desktop)  SKIP_DESKTOP=1 ;;
        -h|--help)       usage; exit 0 ;;
        *)               printf 'Unknown option: %s\n\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done
export DRY_RUN

# shellcheck source=scripts/lib.sh
source "$SCRIPT_DIR/scripts/lib.sh"

if [ "$DRY_RUN" != 1 ] && [ "$(id -u)" -eq 0 ]; then
    die "Run as your normal user, not root (the script uses sudo itself)."
fi
if [ "$DRY_RUN" != 1 ]; then
    command -v sudo >/dev/null 2>&1 || die "sudo is required."
fi
[ -r /etc/os-release ] || die "/etc/os-release not found."
# shellcheck disable=SC1091
. /etc/os-release

DISTRO=""
case "${ID:-}" in
    debian) DISTRO="debian" ;;
    arch)   DISTRO="arch" ;;
esac
if [ -z "$DISTRO" ]; then
    case "${ID_LIKE:-}" in
        *debian*) DISTRO="debian" ;;
        *arch*)   DISTRO="arch" ;;
    esac
fi
if [ -z "$DISTRO" ]; then
    die "Unsupported distribution: ${PRETTY_NAME:-unknown}. Supported: Debian testing (forky/sid) and Arch Linux."
fi
export DISTRO

if [ "$DISTRO" = "debian" ]; then
    case "${VERSION_CODENAME:-${VERSION:-}}" in
        forky|sid|testing) ;;
        *) warn "Detected Debian '${VERSION_CODENAME:-${VERSION:-unknown}}'; this setup targets Debian testing (forky/sid). Continuing anyway." ;;
    esac
fi
if [ "$(uname -m)" != "x86_64" ]; then
    warn "This setup was captured on x86_64 (amd64); some pinned downloads may not match $(uname -m)."
fi

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/system-setup.XXXXXX")"
export WORK_DIR
BACKUP_DIR="$HOME/.system-setup-backup-$(date +%Y%m%d-%H%M%S)"
export BACKUP_DIR
cleanup() { rm -rf -- "$WORK_DIR"; }
trap cleanup EXIT

case "$DISTRO" in
    debian) source "$SCRIPT_DIR/scripts/debian.sh" ;;
    arch)   source "$SCRIPT_DIR/scripts/arch.sh" ;;
esac
source "$SCRIPT_DIR/scripts/userland.sh"
source "$SCRIPT_DIR/scripts/desktop.sh"

if [ "$DRY_RUN" = 1 ]; then
    log "DRY RUN: no changes will be made."
else
    log "Requesting sudo privileges..."
    sudo -v || die "sudo authentication failed."
fi

log "Detected ${PRETTY_NAME:-$DISTRO} (family: $DISTRO)"

if [ "$SKIP_PACKAGES" = 0 ]; then
    log "Stage 1/4: native packages"
    if [ "$DISTRO" = "debian" ]; then debian_install_packages; else arch_install_packages; fi
else
    log "Skipping stage 1/4: native packages"
fi

if [ "$SKIP_APPS" = 0 ]; then
    log "Stage 2/4: third-party applications"
    if [ "$DISTRO" = "debian" ]; then debian_install_apps; else arch_install_apps; fi
else
    log "Skipping stage 2/4: third-party applications"
fi

if [ "$SKIP_USERLAND" = 0 ]; then
    log "Stage 3/4: user-level tools and toolchains"
    install_userland
else
    log "Skipping stage 3/4: user-level tools and toolchains"
fi

if [ "$SKIP_DESKTOP" = 0 ]; then
    log "Stage 4/4: dotfiles, wallpapers, system files and services"
    install_desktop
else
    log "Skipping stage 4/4: dotfiles, wallpapers, system files and services"
fi

log "Setup complete."
if [ "$DRY_RUN" = 0 ]; then
    cat <<EOF

Next steps:
  * Log out and back in (or reboot) so new groups (docker/uaccess) apply.
  * There is no display manager: log in on a TTY and run: start-hyprland
  * Check the desktop: ~/.config/quickshell/tools/doctor.sh
  * Sign in to apps manually (gh auth login, Proton VPN, Geph, Throne,
    LocalSend, Obsidian sync, OpenCode/GitHub MCP token, monid key,
    browse browser pairing). See README.md.
EOF
fi
