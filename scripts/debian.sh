#!/usr/bin/env bash
# Debian testing (forky/sid) stages. Sourced by install.sh.

debian_install_packages() {
    local pkgs_file="$REPO_DIR/packages/debian.txt"
    local pkgs=()
    mapfile -t pkgs < <(grep -vE '^[[:space:]]*(#|$)' "$pkgs_file")
    [ "${#pkgs[@]}" -gt 0 ] || die "No packages found in $pkgs_file"

    if is_dry; then
        printf '  [dry-run] apt-get update\n'
        printf '  [dry-run] apt-get install -y (%s packages from packages/debian.txt)\n' "${#pkgs[@]}"
        printf '  [dry-run] apt-get install -y --no-install-recommends sddm qml6-module-qtquick qml6-module-qtquick-controls qml6-module-qtquick-layouts qml6-module-qtquick-window\n'
        return 0
    fi

    log "Installing ${#pkgs[@]} native Debian packages..."
    sudo env DEBIAN_FRONTEND=noninteractive apt-get update
    sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y "${pkgs[@]}"
    debian_install_display_manager
}

debian_install_display_manager() {
    log "Installing SDDM display manager (Qt6 QML modules, no extra theme packages)..."
    sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        sddm \
        qml6-module-qtquick \
        qml6-module-qtquick-controls \
        qml6-module-qtquick-layouts \
        qml6-module-qtquick-window
}

debian_add_brave_repo() {
    log "Adding Brave apt repository..."
    local key="$WORK_DIR/brave-browser-archive-keyring.gpg"
    download "https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg" "$key"
    sudo install -D -m 0644 "$key" /usr/share/keyrings/brave-browser-archive-keyring.gpg
    sudo install -D -m 0644 \
        "$REPO_DIR/system/apt/brave-browser-release.sources" \
        /etc/apt/sources.list.d/brave-browser-release.sources
}

debian_add_docker_repo() {
    log "Adding Docker apt repository..."
    local key="$WORK_DIR/docker.asc"
    download "https://download.docker.com/linux/debian/gpg" "$key"
    sudo install -D -m 0644 "$key" /etc/apt/keyrings/docker.asc
    sudo install -D -m 0644 \
        "$REPO_DIR/system/apt/docker.sources" \
        /etc/apt/sources.list.d/docker.sources
}

debian_add_protonvpn_repo() {
    log "Adding Proton VPN apt repository..."
    local deb="$WORK_DIR/protonvpn-stable-release_1.0.10_all.deb"
    download "https://repo.protonvpn.com/debian/dists/stable/main/binary-all/protonvpn-stable-release_1.0.10_all.deb" "$deb"
    sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y "$deb"
}

debian_install_geph() {
    log "Installing Geph 5.8.0 (native Debian package)..."
    local deb="$REPO_DIR/assets/geph/gephgui-wry_5.8.0_amd64.deb"
    [ -f "$deb" ] || die "Missing bundled Geph package: $deb"
    sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y "$deb"
}

debian_install_apps() {
    debian_add_brave_repo
    debian_add_docker_repo
    debian_add_protonvpn_repo

    log "Refreshing apt indexes and installing third-party apt packages..."
    sudo env DEBIAN_FRONTEND=noninteractive apt-get update
    sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y \
        brave-browser \
        docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin \
        proton-vpn-gnome-desktop proton-vpn-daemon

    log "Installing GitHub CLI 2.107.0 (.deb from GitHub releases)..."
    apt_install_deb \
        "https://github.com/cli/cli/releases/download/v2.107.0/gh_2.107.0_linux_amd64.deb" \
        "gh_2.107.0_linux_amd64.deb"

    log "Installing Obsidian 1.15.1..."
    apt_install_deb \
        "https://github.com/obsidianmd/obsidian-releases/releases/download/v1.15.1/obsidian_1.15.1_amd64.deb" \
        "obsidian_1.15.1_amd64.deb"

    log "Installing OpenCode Desktop 2.5.1..."
    apt_install_deb \
        "https://github.com/anomalyco/opencode/releases/download/v2.5.1/opencode-desktop-linux-amd64.deb" \
        "opencode-desktop-linux-amd64.deb"

    log "Installing LocalSend 1.19.0..."
    apt_install_deb \
        "https://github.com/localsend/localsend/releases/download/v1.19.0/LocalSend-1.19.0-linux-x86-64.deb" \
        "LocalSend-1.19.0-linux-x86-64.deb"

    log "Installing Hex voice dictation..."
    apt_install_deb \
        "https://anoma.ly/hex/download/linux-x64-deb" \
        "hex.deb"

    debian_install_geph

    log "Installing Throne 1.4.6 to /opt/Throne..."
    sudo python3 "$REPO_DIR/scripts/install_throne.py"

    if getent group docker >/dev/null 2>&1 || is_dry; then
        log "Adding $USER to the docker group..."
        sudo usermod -aG docker "$USER"
    fi
}
