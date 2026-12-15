#!/usr/bin/env bash
# User-level toolchains and tools installed by upstream installers / tarballs.
# Shared by Debian testing and Arch Linux. Sourced by install.sh.

ensure_rust() {
    if [ ! -x "$HOME/.cargo/bin/rustc" ]; then
        log "Installing Rust toolchain with rustup..."
        if is_dry; then
            printf '  [dry-run] install rustup (stable, default profile, --no-modify-path)\n'
        else
            curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs -o "$WORK_DIR/rustup-init.sh"
            sh "$WORK_DIR/rustup-init.sh" -y --default-toolchain stable --profile default --no-modify-path
        fi
    else
        log "Rust toolchain already present."
    fi

    if [ -f "$HOME/.cargo/env" ]; then
        # shellcheck disable=SC1091
        . "$HOME/.cargo/env"
    fi
    export PATH="$HOME/.cargo/bin:$PATH"

    if [ -x "$HOME/.cargo/bin/rustup" ] && ! is_dry; then
        if ! "$HOME/.cargo/bin/rustup" component list --installed 2>/dev/null | grep -q '^rust-src'; then
            run "$HOME/.cargo/bin/rustup" component add rust-src || warn "Could not add rust-src component"
        fi
    elif is_dry; then
        printf '  [dry-run] rustup component add rust-src (if missing)\n'
    fi
}

ensure_go() {
    local version="1.27.5"
    if [ -x /usr/local/go/bin/go ] && /usr/local/go/bin/go version 2>/dev/null | grep -q "go${version}"; then
        log "Go $version already present in /usr/local/go."
        return 0
    fi

    log "Installing Go $version into /usr/local/go..."
    local tgz="$WORK_DIR/go${version}.linux-amd64.tar.gz"
    download "https://go.dev/dl/go${version}.linux-amd64.tar.gz" "$tgz"
    sudo rm -rf /usr/local/go
    sudo tar -C /usr/local -xzf "$tgz"
}

ensure_corepack_shims() {
    if ! command -v corepack >/dev/null 2>&1; then
        if [ "${DISTRO:-}" = "debian" ]; then
            log "Installing corepack globally with npm (provides pnpm/yarn shims)..."
            sudo npm install -g corepack
        else
            warn "corepack is not installed; install the Arch 'corepack' package."
            return 0
        fi
    fi

    if ! command -v pnpm >/dev/null 2>&1 || ! command -v yarn >/dev/null 2>&1; then
        if command -v corepack >/dev/null 2>&1 || is_dry; then
            log "Enabling corepack shims (pnpm, yarn)..."
            sudo corepack enable || warn "corepack enable failed; run 'sudo corepack enable' manually"
        fi
    fi
}

install_zed() {
    if [ -x "$HOME/.local/zed.app/bin/zed" ] || command -v zed >/dev/null 2>&1; then
        log "Zed already installed."
        return 0
    fi
    log "Installing Zed via the official zed.dev installer..."
    if is_dry; then
        printf '  [dry-run] curl -fsSL https://zed.dev/install.sh | sh\n'
        return 0
    fi
    curl -fsSL https://zed.dev/install.sh -o "$WORK_DIR/zed-install.sh"
    ( cd "$WORK_DIR" && sh zed-install.sh )
}

install_lua_language_server() {
    local version="3.19.2"
    local dir="$HOME/.local/share/lua-language-server"
    if [ -x "$dir/bin/lua-language-server" ]; then
        log "lua-language-server already installed in $dir."
        return 0
    fi
    log "Installing lua-language-server $version into ~/.local/share/lua-language-server..."
    local tgz="$WORK_DIR/lua-language-server-${version}-linux-x64.tar.gz"
    download "https://github.com/LuaLS/lua-language-server/releases/download/${version}/lua-language-server-${version}-linux-x64.tar.gz" "$tgz"
    if is_dry; then
        printf '  [dry-run] extract %s -> %s\n' "$tgz" "$dir"
        return 0
    fi
    rm -rf -- "$dir"
    mkdir -p "$dir"
    tar -xzf "$tgz" -C "$dir"
}

install_monid() {
    if [ -e "$HOME/.local/bin/monid" ] || command -v monid >/dev/null 2>&1; then
        log "monid CLI already installed."
        return 0
    fi
    log "Installing monid CLI (@monid-ai/cli) into ~/.local..."
    run npm install --prefix "$HOME/.local" -g @monid-ai/cli
}

install_browse() {
    local src="$REPO_DIR/assets/bin/browse"
    local dst="$HOME/.local/bin/browse"
    [ -f "$src" ] || die "Missing $src"
    if [ -f "$dst" ] && cmp -s "$src" "$dst"; then
        log "browse binary already up to date."
        return 0
    fi
    log "Installing browse binary to ~/.local/bin/browse..."
    if is_dry; then
        printf '  [dry-run] install -Dm0755 %s %s\n' "$src" "$dst"
        return 0
    fi
    backup_path "$dst"
    install -Dm0755 "$src" "$dst"
}

install_amane() {
    export PATH="$HOME/.cargo/bin:$PATH"
    if command -v amane >/dev/null 2>&1; then
        log "amane CLI already installed."
        return 0
    fi
    log "Installing amane CLI from https://github.com/MystiaFin/amane (cargo build, may take a few minutes)..."
    run cargo install --locked --git https://github.com/MystiaFin/amane.git amane-cli
}

install_userland() {
    ensure_rust
    ensure_go
    ensure_corepack_shims
    install_zed
    install_lua_language_server
    install_monid
    install_browse
    install_amane

    # Make the lua-language-server wrapper available even if the desktop stage is skipped.
    local wrapper_src="$REPO_DIR/dotfiles/home/.local/bin/lua-language-server"
    local wrapper_dst="$HOME/.local/bin/lua-language-server"
    if [ -f "$wrapper_src" ] && [ ! -f "$wrapper_dst" ]; then
        if is_dry; then
            printf '  [dry-run] install -Dm0755 %s %s\n' "$wrapper_src" "$wrapper_dst"
        else
            install -Dm0755 "$wrapper_src" "$wrapper_dst"
        fi
    fi
}
