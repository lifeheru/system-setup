#!/usr/bin/env bash
# Dotfiles, wallpapers, desktop entries, system files and service enablement.
# Shared by Debian testing and Arch Linux. Sourced by install.sh.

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
    rm -rf -- "$dst"
    cp -a -- "$src" "$dst"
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
    # so the Exec path is right on both Debian and Arch.
    log "Generating Brave desktop overrides (--silent-debugger-extension-api)..."
    local appdir="$HOME/.local/share/applications"
    local name src dst
    local made_brave=0 made_com=0
    for name in brave-browser.desktop com.brave.Browser.desktop; do
        src="/usr/share/applications/$name"
        dst="$appdir/$name"
        [ -f "$src" ] || continue
        if is_dry; then
            printf '  [dry-run] generate %s from %s\n' "${dst#"$HOME"/}" "$src"
            [ "$name" = "brave-browser.desktop" ] && made_brave=1
            [ "$name" = "com.brave.Browser.desktop" ] && made_com=1
            continue
        fi
        backup_path "$dst"
        mkdir -p "$appdir"
        sed -E '/^Exec=/ s|^(Exec=[^ ]+)|\1 --silent-debugger-extension-api|' "$src" > "$dst"
        [ "$name" = "brave-browser.desktop" ] && made_brave=1
        [ "$name" = "com.brave.Browser.desktop" ] && made_com=1
    done
    # Brave packaging on Arch only ships brave-browser.desktop, while on
    # Debian there is also a NoDisplay com.brave.Browser.desktop used by the
    # XDG portal. Create the portal-facing variant when it is missing.
    if [ "$made_brave" = 1 ] && [ "$made_com" = 0 ]; then
        if is_dry; then
            printf '  [dry-run] generate .local/share/applications/com.brave.Browser.desktop (NoDisplay copy)\n'
        elif [ -f "$appdir/brave-browser.desktop" ]; then
            dst="$appdir/com.brave.Browser.desktop"
            backup_path "$dst"
            awk '{ print } /^Actions=/ && !done { print "NoDisplay=true"; done=1 }' \
                "$appdir/brave-browser.desktop" > "$dst"
            chmod 0644 "$dst"
        fi
    fi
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
    local system_units=()
    case "${DISTRO:-}" in
        debian) system_units=(docker containerd NetworkManager bluetooth avahi-daemon udisks2 ssh) ;;
        arch)   system_units=(docker containerd NetworkManager bluetooth avahi-daemon udisks2 sshd) ;;
    esac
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

install_desktop() {
    install_dotfiles
    install_wallpapers
    generate_brave_desktop_overrides
    install_system_files
    enable_services
    if ! is_dry && [ -d "$BACKUP_DIR" ]; then
        log "Backup of replaced files: $BACKUP_DIR"
    fi
}
