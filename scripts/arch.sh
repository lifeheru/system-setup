#!/usr/bin/env bash
# Arch Linux stages. Sourced by install.sh.

arch_install_packages() {
    local pkgs_file="$REPO_DIR/packages/arch.txt"
    local pkgs=()
    mapfile -t pkgs < <(grep -vE '^[[:space:]]*(#|$)' "$pkgs_file")
    [ "${#pkgs[@]}" -gt 0 ] || die "No packages found in $pkgs_file"

    if is_dry; then
        printf '  [dry-run] pacman -Syu --needed --noconfirm (%s packages from packages/arch.txt)\n' "${#pkgs[@]}"
        return 0
    fi

    log "Installing ${#pkgs[@]} official packages with pacman..."
    sudo pacman -Syu --needed --noconfirm "${pkgs[@]}"
}

aur_install() {
    local pkg
    for pkg in "$@"; do
        if pacman -Q "$pkg" >/dev/null 2>&1; then
            log "AUR package $pkg is already installed."
            continue
        fi
        if is_dry; then
            printf '  [dry-run] git clone https://aur.archlinux.org/%s.git && makepkg -si --noconfirm\n' "$pkg"
            continue
        fi
        local dir="$WORK_DIR/aur-$pkg"
        rm -rf -- "$dir"
        log "Building AUR package: $pkg"
        git clone --depth=1 "https://aur.archlinux.org/$pkg.git" "$dir"
        ( cd "$dir" && makepkg -si --noconfirm )
    done
}

arch_install_apps() {
    local pkgs_file="$REPO_DIR/packages/arch-aur.txt"
    local pkgs=()
    mapfile -t pkgs < <(grep -vE '^[[:space:]]*(#|$)' "$pkgs_file")
    [ "${#pkgs[@]}" -gt 0 ] || die "No packages found in $pkgs_file"

    if ! is_dry && ! command -v makepkg >/dev/null 2>&1; then
        die "makepkg not found. Install base-devel first (run the packages stage without --skip-packages)."
    fi

    log "Installing ${#pkgs[@]} AUR packages: ${pkgs[*]}"
    aur_install "${pkgs[@]}"

    if getent group docker >/dev/null 2>&1 || is_dry; then
        log "Adding $USER to the docker group..."
        sudo usermod -aG docker "$USER"
    fi
}
