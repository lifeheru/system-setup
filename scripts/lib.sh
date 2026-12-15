#!/usr/bin/env bash
# Shared helpers for the system-setup installer. Sourced by install.sh.

DRY_RUN="${DRY_RUN:-0}"
REPO_DIR="${REPO_DIR:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." >/dev/null 2>&1 && pwd)}"
WORK_DIR="${WORK_DIR:-$(mktemp -d "${TMPDIR:-/tmp}/system-setup.XXXXXX")}"
BACKUP_DIR="${BACKUP_DIR:-$HOME/.system-setup-backup-$(date +%Y%m%d-%H%M%S)}"

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

is_dry() { [ "${DRY_RUN:-0}" = 1 ]; }

# Print a command instead of running it in --dry-run mode.
run() {
    if is_dry; then
        printf '  [dry-run] %s\n' "$(printf '%q ' "$@")"
        return 0
    fi
    "$@"
}

# sudo wrapper that respects --dry-run.
sudo() {
    if is_dry; then
        printf '  [dry-run] sudo %s\n' "$*"
        return 0
    fi
    command sudo "$@"
}

# Download a file; skipped in --dry-run mode.
download() {
    local url="$1" dest="$2"
    if is_dry; then
        printf '  [dry-run] curl -fsSL -o %q %q\n' "$dest" "$url"
        return 0
    fi
    curl -fsSL --retry 3 --connect-timeout 30 -o "$dest" "$url"
}

# Back up an existing path under $HOME into $BACKUP_DIR before replacing it.
backup_path() {
    local path="$1"
    if [ ! -e "$path" ] && [ ! -L "$path" ]; then
        return 0
    fi
    local rel="${path#"$HOME"/}"
    local dest="$BACKUP_DIR/$rel"
    if is_dry; then
        printf '  [dry-run] backup %s -> %s\n' "$path" "$dest"
        return 0
    fi
    mkdir -p "$(dirname -- "$dest")"
    cp -a -- "$path" "$dest"
}

# apt-get install a downloaded local .deb on Debian.
apt_install_deb() {
    local url="$1" name="$2"
    local deb="$WORK_DIR/$name"
    download "$url" "$deb"
    sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y "$deb"
}
