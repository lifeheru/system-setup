#!/usr/bin/env bash
# Dotfiles, wallpapers, desktop entries, system files and service enablement.
# Sourced by install.sh.

DOTFILES_DIR="$REPO_DIR/dotfiles/home"

copy_path() {
    local src="$1" dst="$2"
    [ -e "$src" ] || die "Missing repo file: $src"
    backup_path "$dst"
    if is_dry; then
        printf '  [dry-run] copy %s -> %s\n' "${src#"$REPO_DIR"/}" "${dst#"$HOME"/}"
        return 0
    fi
    mkdir -p "$(dirname -- "$dst")"
    if [ -d "$src" ]; then
        # Build the replacement beside the target, then swap it in. Hyprland and
        # other watchers never see a half-copied config directory.
        local tmp="${dst}.system-setup-new.$$"
        rm -rf -- "$tmp"
        cp -a -- "$src" "$tmp"
        rm -rf -- "$dst"
        mv -- "$tmp" "$dst"
    else
        rm -f -- "$dst"
        cp -a -- "$src" "$dst"
    fi
}

install_dotfiles() {
    log "Installing dotfiles into $HOME (existing files are backed up)..."
    local items=(
        ".config/apple-theme"
        ".config/btop"
        ".config/fontconfig"
        ".config/foot"
        ".config/fish"
        ".config/gtk-3.0"
        ".config/gtk-4.0"
        ".config/hypr"
        ".config/nvim"
        ".config/zed"
        ".config/quickshell"
        ".config/opencode/opencode.json"
        ".config/opencode/skills"
        ".config/browse/settings.json"
        ".config/monid/config.yaml"
        ".config/gh/config.yml"
        ".config/mimeapps.list"
        ".config/user-dirs.dirs"
        ".config/user-dirs.locale"
        ".config/autostart/anomaly.hex.desktop"
        ".config/README.md"
        ".bashrc"
        ".profile"
        ".gitconfig"
        ".local/bin/lua-language-server"
        ".local/share/applications/throne-url-handler.desktop"
        ".local/share/Throne/throne.png"
    )
    local rel
    for rel in "${items[@]}"; do
        copy_path "$DOTFILES_DIR/$rel" "$HOME/$rel"
    done

    # The committed files contain the original PC's /home/heru paths. Rewrite
    # them for the current user so the setup works under any home directory.
    if is_dry; then
        printf '  [dry-run] rewrite /home/heru -> %s in installed config files\n' "$HOME"
    else
        local f
        for f in \
            "$HOME/.config/hypr/.wallpaper" \
            "$HOME/.config/hypr/hyprpaper.conf" \
            "$HOME/.config/quickshell/views/WallpaperView.qml" \
            "$HOME/.config/opencode/opencode.json" \
            "$HOME/.config/browse/settings.json" \
            "$HOME/.local/share/applications/throne-url-handler.desktop"
        do
            [ -f "$f" ] || continue
            sed -i "s|/home/heru|${HOME}|g" "$f"
        done
    fi
}

install_fonts() {
    log "Installing Apple SF fonts to ~/.local/share/fonts..."
    local src="$REPO_DIR/assets/fonts/families"
    local dst="$HOME/.local/share/fonts"
    [ -d "$src" ] || die "Missing fonts directory: $src"
    if is_dry; then
        printf '  [dry-run] copy %s/* -> %s/ and run fc-cache -f\n' "${src#"$REPO_DIR"/}" "${dst#"$HOME"/}"
        return 0
    fi
    mkdir -p "$dst"
    # copy_path already keeps existing files; skip files that are hardlinked to
    # the checkout so cp does not warn "are the same file" for every font.
    local f rel
    while IFS= read -r -d '' f; do
        rel="${f#"$src"/}"
        if [ -e "$dst/$rel" ] && [ "$f" -ef "$dst/$rel" ]; then
            continue
        fi
        mkdir -p "$(dirname -- "$dst/$rel")"
        cp -a -- "$f" "$dst/$rel"
    done < <(find "$src" -type f -print0)
    if command -v fc-cache >/dev/null 2>&1; then
        fc-cache -f "$dst" >/dev/null 2>&1 || warn "fc-cache failed"
    fi
}

install_sddm() {
    log "Installing SDDM theme (apple-clean) and configuration..."
    local src="$REPO_DIR/system/sddm/themes/apple-clean"
    local dst="/usr/share/sddm/themes/apple-clean"
    [ -d "$src" ] || die "Missing SDDM theme directory: $src"
    if is_dry; then
        printf '  [dry-run] install %s -> %s\n' "${src#"$REPO_DIR"/}" "$dst"
        printf '  [dry-run] install system/sddm/conf.d/10-system-setup.conf -> /etc/sddm.conf.d/10-system-setup.conf\n'
        printf '  [dry-run] systemctl enable sddm.service\n'
        return 0
    fi
    sudo rm -rf -- "$dst"
    sudo install -d -m 0755 "$dst"
    sudo install -m 0644 "$src"/* "$dst"/
    sudo install -D -m 0644 \
        "$REPO_DIR/system/sddm/conf.d/10-system-setup.conf" \
        /etc/sddm.conf.d/10-system-setup.conf
    if [ -f /usr/lib/systemd/system/sddm.service ]; then
        sudo systemctl enable sddm.service >/dev/null 2>&1 || warn "Could not enable sddm.service"
        log "SDDM enabled as display-manager.service (starts on next boot)."
    else
        warn "sddm.service not found; install the packages stage first."
    fi
}

install_wallpapers() {
    log "Installing wallpapers to ~/Pictures/wallpapers..."
    local src="$REPO_DIR/assets/wallpapers"
    local dst="$HOME/Pictures/wallpapers"
    [ -d "$src" ] || die "Missing wallpapers directory: $src"
    backup_path "$dst"
    if is_dry; then
        printf '  [dry-run] copy %s/* -> %s/\n' "${src#"$REPO_DIR"/}" "${dst#"$HOME"/}"
        return 0
    fi
    rm -rf -- "$dst"
    mkdir -p "$dst"
    cp -a -- "$src"/. "$dst"/
}

generate_brave_desktop_overrides() {
    # Brave's UI uses this flag to hide the debugger banner used by extensions
    # such as NoScript. Generate overrides from the installed desktop entries
    # so the Exec path is right.
    log "Generating Brave desktop overrides (--silent-debugger-extension-api)..."
    local appdir="$HOME/.local/share/applications"
    local name src dst
    for name in brave-browser.desktop com.brave.Browser.desktop; do
        src="/usr/share/applications/$name"
        dst="$appdir/$name"
        [ -f "$src" ] || continue
        if is_dry; then
            printf '  [dry-run] generate %s from %s\n' "${dst#"$HOME"/}" "$src"
            continue
        fi
        backup_path "$dst"
        mkdir -p "$appdir"
        sed -E '/^Exec=/ s|^(Exec=[^ ]+)|\1 --silent-debugger-extension-api|' "$src" > "$dst"
    done
    if ! is_dry && command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database "$appdir" >/dev/null 2>&1 || true
    fi
}

install_system_files() {
    log "Installing system files (hyprscreenshot, udev uinput rule, sysctl)..."
    sudo install -D -m 0755 "$REPO_DIR/assets/bin/hyprscreenshot" /usr/local/bin/hyprscreenshot
    sudo install -D -m 0644 \
        "$REPO_DIR/system/etc/udev/rules.d/60-uinput-uaccess.rules" \
        /etc/udev/rules.d/60-uinput-uaccess.rules
    sudo install -D -m 0644 \
        "$REPO_DIR/system/etc/sysctl.d/30-brave.conf" \
        /etc/sysctl.d/30-brave.conf
    if ! is_dry; then
        sudo udevadm control --reload-rules 2>/dev/null || true
        sudo udevadm trigger --name-match=uinput 2>/dev/null || true
    fi
}

enable_services() {
    log "Enabling system services..."
    local system_units=(docker containerd NetworkManager bluetooth avahi-daemon udisks2 ssh)
    local u
    for u in "${system_units[@]}"; do
        if is_dry; then
            printf '  [dry-run] systemctl enable --now %s.service\n' "$u"
            continue
        fi
        if systemctl list-unit-files "$u.service" --no-legend 2>/dev/null | grep -q .; then
            sudo systemctl enable --now "$u.service" || warn "Could not enable $u.service"
        else
            warn "Unit $u.service not found; skipping"
        fi
    done

    log "Enabling user services..."
    local user_units=(hyprpaper.service ydotool.service mpris-proxy.service foot-server.socket)
    if ! is_dry && ! systemctl --user show-environment >/dev/null 2>&1; then
        warn "systemd user session is not available right now."
        warn "After starting Hyprland, run: systemctl --user enable --now ${user_units[*]}"
        return 0
    fi
    for u in "${user_units[@]}"; do
        if is_dry; then
            printf '  [dry-run] systemctl --user enable %s\n' "$u"
            continue
        fi
        if systemctl --user list-unit-files "$u" --no-legend 2>/dev/null | grep -q .; then
            systemctl --user enable "$u" >/dev/null 2>&1 || warn "Could not enable user unit $u"
        else
            warn "User unit $u not found; skipping"
        fi
    done
}

install_update_launcher() {
    # Remember the checkout location so Settings can launch its GitHub updater.
    local state_dir="$HOME/.local/state/system-setup"
    local repo_file="$state_dir/repo-path"
    local launcher="$HOME/.local/bin/system-setup-update"

    log "Installing the system-setup update command..."
    backup_path "$launcher"
    if is_dry; then
        printf '  [dry-run] write %s -> %s\n' "$REPO_DIR" "$repo_file"
        printf '  [dry-run] install system-setup-update -> %s\n' "$launcher"
        return 0
    fi

    mkdir -p "$state_dir" "$HOME/.local/bin"
    printf '%s\n' "$REPO_DIR" > "$repo_file"
    cat > "$launcher" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail

repo_file="$HOME/.local/state/system-setup/repo-path"
if [ ! -r "$repo_file" ]; then
    echo "system-setup checkout path is not configured. Re-run install.sh." >&2
    exit 1
fi

repo="$(cat "$repo_file")"
if [ ! -f "$repo/scripts/update.sh" ]; then
    echo "The saved repository path is missing or has moved: $repo" >&2
    echo "Run the updater from your cloned system-setup repository." >&2
    exit 1
fi

exec bash "$repo/scripts/update.sh" "$@"
EOF
    chmod 0755 "$launcher"
}

install_desktop() {
    # Install the updater first. A later sudo/auth failure must not leave the
    # Settings update buttons without their launcher.
    install_update_launcher

    install_dotfiles
    install_fonts
    install_wallpapers
    generate_brave_desktop_overrides

    # Generate every themed config from the committed Skyglass token source
    # before the sudo stages, so a blocked SDDM/system update cannot leave the
    # installed palette stale. This also applies the selected palette.
    local theme_apply="$HOME/.config/apple-theme/apply.sh"
    if ! is_dry && [ -x "$theme_apply" ]; then
        "$theme_apply" || warn "Could not regenerate the desktop theme."
    fi

    install_sddm
    install_system_files
    enable_services

    # Reload once more after every stage so Hyprland never keeps a stale parse
    # error from the moment its config directory was being replaced.
    if ! is_dry && command -v hyprctl >/dev/null 2>&1 && hyprctl version >/dev/null 2>&1; then
        hyprctl reload >/dev/null 2>&1 || true
    fi

    if ! is_dry && [ -d "$BACKUP_DIR" ]; then
        log "Backup of replaced files: $BACKUP_DIR"
    fi
}
