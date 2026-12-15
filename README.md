# System setup — Hyprland + Quickshell (Debian testing / Arch Linux)

Private backup and reproducible installer for the desktop setup of this PC:
Hyprland with a Lua config, a custom Quickshell "island" shell, the
`apple-theme` palette generator, dotfiles, wallpapers, system files, and all
installed tools/apps.

The installer supports **Debian testing (forky/sid)** and **Arch Linux**
(x86_64) and aims for the same resulting desktop on both.

## Quick start

```sh
git clone git@github.com:lifeheru/system-setup.git
cd system-setup

./install.sh --dry-run     # preview every action, changes nothing
./install.sh               # install everything
```

Run as your normal user (not root) with `sudo` available. The script calls
`sudo` itself where needed, backs up any existing dotfiles to
`~/.system-setup-backup-<timestamp>/`, and is safe to re-run.

### Prerequisites

- **x86_64** machine (most pinned `.deb` downloads and the bundled binaries are
  amd64). The hardware/firmware packages mirror the original Intel laptop; see
  the notes below.
- **Debian testing (forky/sid)** with `sudo` installed and your user allowed to
  use it. A fresh minimal Debian testing install is enough; the installer adds
  the Brave, Docker and Proton VPN apt repositories itself.
- **Arch Linux** with the `base` and `linux`/`linux-firmware` packages installed
  and a normal user that can run `sudo` (e.g. in `wheel` with `base-devel` or
  `sudo` installed). `git`, `base-devel` and the AUR helper tooling are handled
  by the installer (`makepkg` from `base-devel`, no separate AUR helper is
  needed). No display manager is required.
- About 5 GB of free disk space (desktop packages, third-party apps, Rust
  toolchain, Go, Zed, Docker images, and a few temporary downloads).
- Network access during installation.

Optional selective stages:

```sh
./install.sh --skip-packages   # only third-party apps + user tools + desktop
./install.sh --skip-apps       # native packages + user tools + desktop
./install.sh --skip-userland   # packages + apps + desktop
./install.sh --skip-desktop    # packages + apps + user tools only
```

### Post-install manual steps

1. **Log out and back in (or reboot)** so new group memberships
   (`docker`, `uaccess`) apply.
2. **Start Hyprland**: the original machine has no display manager. Log in on a
   TTY and run `start-hyprland`, then check
   `~/.config/quickshell/tools/doctor.sh`.
3. **GitHub CLI**: `gh auth login` (`.gitconfig` uses `gh` as git credential
   helper). The repo itself is cloned from GitHub, so you already have access.
4. **OpenCode GitHub MCP token** (not stored in this repo):
   ```sh
   mkdir -p ~/.config/opencode/secrets
   gh auth token > ~/.config/opencode/secrets/github-token
   chmod 600 ~/.config/opencode/secrets/github-token
   ```
   `~/.config/opencode/opencode.json` reads that file. OpenCode also creates
   its own `service.json` on first run (not included).
5. **browse**: start Brave, install/connect the browse extension and pair:
   `browse install` (the `browse` binary version 0.4.0 is bundled here; browser
   profiles/tokens are not).
6. **monid**: add your API key with `monid keys add` (credentials were
   intentionally not committed).
7. **Sign in to apps**: Proton VPN, Geph, Throne, LocalSend, Obsidian
   (vault/sync), Hex (keyboard shortcut setup), Brave (sync bookmarks etc.).
8. **Optional Apple fonts**: see [`assets/fonts/README.md`](assets/fonts/README.md).
   The theme maps SF names to Inter / JetBrains Mono, so the desktop looks
   correct without them.
9. If user systemd was unavailable during install, enable user units after
   entering Hyprland:
   ```sh
   systemctl --user enable --now hyprpaper ydotool mpris-proxy foot-server.socket
   ```

## What is included

```
install.sh                 main installer (Debian testing + Arch)
packages/
  debian.txt               native Debian testing packages
  arch.txt                 official Arch packages
  arch-aur.txt             AUR packages
scripts/
  lib.sh                   shared helpers (logging, sudo/download wrappers, backup)
  debian.sh                apt repos, third-party .deb/Flatpak apps
  arch.sh                  pacman + AUR (makepkg) apps
  userland.sh              Rust, Go, Zed, LuaLS, monid, browse, amane, corepack
  desktop.sh               dotfiles, wallpapers, desktop entries, system files, services
  install_throne.py        non-interactive Throne installer (/opt/Throne)
  verify.sh                post-install sanity checks
dotfiles/home/             files copied into $HOME
  .bashrc, .profile, .gitconfig
  .config/apple-theme/     palette tokens + generator (tokens.json -> everything)
  .config/hypr/            Hyprland Lua config, lock screen, wallpaper config
  .config/quickshell/      island shell (launcher, controls, files, notifications)
  .config/foot/            terminal config
  .config/fish/            fish config
  .config/btop/            btop config + theme
  .config/nvim/            Neovim config + LSP (lua_ls with Hyprland stubs, qmlls)
  .config/zed/             Zed settings + Apple theme family
  .config/gtk-3.0/ .config/gtk-4.0/   generated themes
  .config/fontconfig/      SF -> Inter / JetBrains Mono aliases
  .config/opencode/        opencode.json (+ skills); no secrets or service.json
  .config/browse/          browse settings (no tokens)
  .config/monid/           config.yaml (no credentials)
  .config/gh/              config.yml (no hosts.yml/token)
  .config/mimeapps.list, user-dirs.*, autostart/anomaly.hex.desktop
  .local/bin/lua-language-server   wrapper
  .local/share/Throne/throne.png, applications/throne-url-handler.desktop
assets/
  wallpapers/              5 wallpapers -> ~/Pictures/wallpapers
  bin/hyprscreenshot       custom binary -> /usr/local/bin/hyprscreenshot
  bin/browse               browse 0.4.0 binary -> ~/.local/bin/browse
  fonts/README.md          note about optional Apple fonts
system/
  apt/                     Brave + Docker apt .sources files (Debian)
  etc/udev/rules.d/60-uinput-uaccess.rules
  etc/sysctl.d/30-brave.conf
```

The `dotfiles/home/.config` folders come from the curated `~/.config` git repo
(desktop configs only). Files in the repo that contain `/home/heru` are
rewritten to the target user's `$HOME` at install time (hyprpaper/.wallpaper,
Quickshell wallpaper view, opencode.json, browse settings, Throne URL handler).

## Package mapping (Debian testing vs Arch Linux)

| Component | Debian testing | Arch Linux |
|---|---|---|
| Desktop | `hyprland`, `hyprland-guiutils`, `hyprlock`, `hyprpaper`, `hyprpicker`, `hyprpolkitagent`, `hyprwayland-scanner`, `quickshell`, `xdg-desktop-portal-hyprland`, `xdg-desktop-portal-gtk` (apt) | same names (official repos) + `xorg-xwayland` |
| Terminal/CLI | `foot`, `fish`, `neovim`, `fastfetch`, `btop`, `hugo`, `just`, `python3`, `python3-evdev`, `nodejs`, `npm` | `foot`, `fish`, `neovim`, `fastfetch`, `btop`, `hugo`, `just`, `python`, `python-evdev`, `nodejs`, `npm`, `corepack` |
| Brave | official Brave apt repo | AUR `brave-bin` |
| Docker | official Docker apt repo (`docker-ce`, `docker-ce-cli`, `containerd.io`, `docker-buildx-plugin`, `docker-compose-plugin`; suite `trixie`) | `docker`, `docker-buildx`, `docker-compose` |
| Proton VPN | `protonvpn-stable-release` 1.0.10 + `proton-vpn-gnome-desktop`, `proton-vpn-daemon` | `proton-vpn-gtk-app`, `proton-vpn-daemon`, `proton-vpn-cli` |
| GitHub CLI | GitHub release `.deb` 2.107.0 | `github-cli` 2.107.0 |
| Obsidian 1.15.1 | GitHub release `.deb` | `obsidian` |
| OpenCode Desktop 2.5.1 | GitHub release `.deb` | `opencode-desktop` |
| LocalSend | GitHub release `.deb` 1.19.0 | AUR `localsend-bin` (1.19.1) |
| Hex voice dictation 3.8.1 | anoma.ly `.deb` | AUR `hex-bin` 3.8.1 |
| Geph 5.9.4 | official Flatpak bundle | AUR `gephgui-wry-bin` 5.9.4 |
| Throne 1.4.6 | `scripts/install_throne.py` → `/opt/Throne` | AUR `throne-bin` 1.4.6 |
| Zed | official `https://zed.dev/install.sh` → `~/.local/zed.app` | same |
| lua-language-server 3.19.2 | GitHub release tarball → `~/.local/share/lua-language-server` + wrapper | same |
| Rust | `rustup` stable (default profile + `rust-src`) | same |
| Go 1.27.5 | tarball → `/usr/local/go` | same |
| pnpm / yarn | `npm install -g corepack` (5 shims in `/usr/local/bin`) | `corepack` package + `corepack enable` |
| monid CLI | `npm install --prefix ~/.local -g @monid-ai/cli` | same |
| amane CLI | `cargo install --locked --git https://github.com/MystiaFin/amane.git amane-cli` | same |
| browse 0.4.0 | bundled `assets/bin/browse` | same |
| hyprscreenshot | bundled binary → `/usr/local/bin` | same |
| Fonts | `fonts-font-awesome`, `fonts-inter`, `fonts-jetbrains-mono`, `fonts-noto-*` | `otf-font-awesome`, `inter-font`, `ttf-jetbrains-mono`, `noto-fonts*` |

Notes on small intentionally-versioned differences:

- The original Debian machine had Geph **5.8.0** from a local `.deb` that is no
  longer distributed; the Debian path installs the current official **5.9.4**
  Flatpak bundle, and Arch installs the matching **5.9.4** AUR package.
- LocalSend is 1.19.0 on Debian (pinned `.deb`) and 1.19.1 in AUR on Arch.
- `just` was originally `cargo install just` on Debian; the installer uses the
  distro package of the same version (1.59.0) on both distros.
- Hardware/firmware packages (`intel-microcode`, `firmware-*`/`linux-firmware`,
  Intel VA drivers, GRUB) mirror the original Intel laptop; remove or adjust
  them on different hardware. The monitor layout lives in
  `~/.config/hypr/conf/monitors.lua`.
- The installer enables system services (`docker`, `containerd`,
  `NetworkManager`, `bluetooth`, `avahi-daemon`, `udisks2`, `ssh`/`sshd`) and
  user units (`hyprpaper`, `ydotool`, `mpris-proxy`, `foot-server`).

## Deliberately excluded (secrets / personal data)

Never committed here: `~/.ssh`, `~/.config/gh/hosts.yml`,
`~/.config/opencode/secrets/`, `~/.config/opencode/service.json`,
`~/.config/monid/credentials.yaml`, browser profiles (`~/.config/BraveSoftware`),
keyrings (`~/.local/share/keyrings`), browse relay/browser tokens
(`~/.local/share/browse/*`), app data/databases for Brave, Obsidian, Proton,
Throne, Hex, OpenCode, Zed, LocalSend, `~/freellmapi/.env` (and other project
data), shell histories, Trash, backups (`*.bak`), and the Apple font files.
See `assets/fonts/README.md` for how to bring the fonts over manually.

## Verification

```sh
./scripts/verify.sh
~/.config/quickshell/tools/doctor.sh
```

`scripts/verify.sh` checks that the expected commands, configs, wallpapers and
services are present.

## Credits / upstream docs

The detailed Hyprland, Quickshell and apple-theme documentation is included
with the dotfiles and also visible after install:

- `~/.config/README.md`
- `~/.config/hypr/README.md`
- `~/.config/quickshell/README.md`
- `~/.config/apple-theme/README.md`
