# System setup — Hyprland + Quickshell (Debian testing)

Private backup and reproducible installer for the desktop setup of this PC:
Hyprland with a Lua config, a custom Quickshell "island" shell, the
`apple-theme` palette generator, SDDM with a custom minimal "apple-clean"
login theme, dotfiles, wallpapers, Apple SF fonts, system files, and all
installed tools/apps.

The installer targets **Debian testing (forky/sid)** on x86_64. It reproduces
the original machine's desktop and apps.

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

- **Debian testing (forky/sid)** on **x86_64** (pinned `.deb` downloads and
  the bundled binaries are amd64), with `sudo` installed and your user allowed
  to use it. A fresh minimal Debian testing install is enough; the installer
  adds the Brave, Docker and Proton VPN apt repositories itself.
- SDDM is configured as the display manager (no autologin); the installer
  enables it and installs the custom `apple-clean` theme.
- About 6 GB of free disk space (desktop packages, third-party apps, Rust
  toolchain, Go, Zed, Docker images, 573 MB of SF fonts, and temporary
  downloads).
- Network access during installation.
- The hardware/firmware packages mirror the original Intel laptop; see the
  notes below if you install on different hardware.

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
2. **Log in through SDDM**: SDDM starts on boot with the `apple-clean` theme
   (GreenHill wallpaper, clock, translucent login card). Enter your password;
   the Hyprland session is selected automatically. If SDDM is ever
   unavailable, log in on a TTY and run `start-hyprland`. Then check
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
8. **Fonts**: the Apple SF fonts (SF Pro, SF Compact, SF Mono, New York, SF
   Multilingual Extensions) are included and installed to
   `~/.local/share/fonts`; see [`assets/fonts/README.md`](assets/fonts/README.md).
   Fontconfig still maps SF names to Inter / JetBrains Mono as fallback.
9. If user systemd was unavailable during install, enable user units after
   entering Hyprland:
   ```sh
   systemctl --user enable --now hyprpaper ydotool mpris-proxy foot-server.socket
   ```

## What is included

```
install.sh                 main installer (Debian testing)
packages/
  debian.txt               native Debian testing packages
scripts/
  lib.sh                   shared helpers (logging, sudo/download wrappers, backup)
  debian.sh                apt repos, third-party .deb apps, SDDM, Geph deb
  userland.sh              Rust, Go, Zed, LuaLS, monid, browse, amane, corepack
  desktop.sh               dotfiles, fonts, wallpapers, SDDM, desktop entries, system files, services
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
  fonts/families/          Apple SF fonts (573 MB) -> ~/.local/share/fonts
  geph/gephgui-wry_5.8.0_amd64.deb   native Geph 5.8.0 package
system/
  apt/                     Brave + Docker apt .sources files
  sddm/themes/apple-clean/ SDDM login theme (Main.qml, background, metadata)
  sddm/conf.d/10-system-setup.conf   /etc/sddm.conf.d/10-system-setup.conf
  etc/udev/rules.d/60-uinput-uaccess.rules
  etc/sysctl.d/30-brave.conf
```

The `dotfiles/home/.config` folders come from the curated `~/.config` git repo
(desktop configs only). Files in the repo that contain `/home/heru` are
rewritten to the target user's `$HOME` at install time (hyprpaper/.wallpaper,
Quickshell wallpaper view, opencode.json, browse settings, Throne URL handler).

## What gets installed

Native Debian testing packages come from `packages/debian.txt` (Hyprland,
Quickshell, portals, terminal/CLI tools, PipeWire, NetworkManager, BlueZ,
Wayland utilities, fonts, build dependencies, Intel graphics/firmware, GRUB).
Third-party and user-level tools are installed by the scripts:

| Component | Source on Debian testing |
|---|---|
| Desktop | `hyprland`, `hyprland-guiutils`, `hyprlock`, `hyprpaper`, `hyprpicker`, `hyprpolkitagent`, `hyprwayland-scanner`, `quickshell`, `xdg-desktop-portal-hyprland`, `xdg-desktop-portal-gtk` (apt) |
| Display manager | `sddm` + Qt6 QML modules (installed with `--no-install-recommends`), custom `apple-clean` theme, config in `/etc/sddm.conf.d/10-system-setup.conf`, enabled as `display-manager.service` |
| Terminal/CLI | `foot`, `fish`, `neovim`, `fastfetch`, `btop`, `hugo`, `just`, `python3`, `python3-evdev`, `nodejs`, `npm` |
| Brave | official Brave apt repo |
| Docker | official Docker apt repo (`docker-ce`, `docker-ce-cli`, `containerd.io`, `docker-buildx-plugin`, `docker-compose-plugin`; suite `trixie`) |
| Proton VPN | `protonvpn-stable-release` 1.0.10 + `proton-vpn-gnome-desktop`, `proton-vpn-daemon` |
| GitHub CLI | GitHub release `.deb` 2.107.0 |
| Obsidian 1.15.1 | GitHub release `.deb` |
| OpenCode Desktop 2.5.1 | GitHub release `.deb` |
| LocalSend 1.19.0 | GitHub release `.deb` |
| Hex voice dictation 3.8.1 | anoma.ly `.deb` |
| Geph 5.8.0 | bundled native Debian package `assets/geph/gephgui-wry_5.8.0_amd64.deb` (no Flatpak) |
| Throne 1.4.6 | `scripts/install_throne.py` → `/opt/Throne` |
| Zed | official `https://zed.dev/install.sh` → `~/.local/zed.app` |
| lua-language-server 3.19.2 | GitHub release tarball → `~/.local/share/lua-language-server` + wrapper |
| Rust | `rustup` stable (default profile + `rust-src`) |
| Go 1.27.5 | tarball → `/usr/local/go` |
| pnpm / yarn | `npm install -g corepack` (5 shims in `/usr/local/bin`) |
| monid CLI | `npm install --prefix ~/.local -g @monid-ai/cli` |
| amane CLI | `cargo install --locked --git https://github.com/MystiaFin/amane.git amane-cli` |
| browse 0.4.0 | bundled `assets/bin/browse` |
| hyprscreenshot | bundled binary → `/usr/local/bin` |
| Fonts | `fonts-font-awesome`, `fonts-inter`, `fonts-jetbrains-mono`, `fonts-noto-*` + Apple SF fonts from `assets/fonts/families` |

Notes:

- Geph is the native **5.8.0** `.deb` (the version that actually works),
  bundled in `assets/geph/` from the official
  [`geph-official/gephgui-pkg`](https://github.com/geph-official/gephgui-pkg)
  `v5.8.0` release (`geph-linux-5.8.0.deb`). The only change is the package
  control dependency `policykit-1` → `polkitd`, because Debian testing no
  longer provides `policykit-1`; the binaries, desktop file and icon are
  byte-identical to the version installed on the original machine. Flatpak is
  not used.
- **SDDM**: the `apple-clean` theme is a Qt6 QML theme using the GreenHill
  wallpaper, Inter font and a translucent login card. The config sets it as
  the current theme and turns NumLock on; SDDM is enabled without autologin
  and starts on the next boot. Sessions are read from
  `/usr/share/wayland-sessions` and the theme selects the plain `Hyprland`
  session automatically.
- `just` was originally `cargo install just`; the installer uses the Debian
  testing package of the same version (1.59.0).
- Hardware/firmware packages (`intel-microcode`, `firmware-intel-graphics`,
  `firmware-realtek`, `firmware-sof-signed`, Intel VA drivers, GRUB) mirror
  the original Intel laptop; remove or adjust them on different hardware. The
  monitor layout lives in `~/.config/hypr/conf/monitors.lua`.
- The installer enables system services (`docker`, `containerd`,
  `NetworkManager`, `bluetooth`, `avahi-daemon`, `udisks2`, `ssh`) and user
  units (`hyprpaper`, `ydotool`, `mpris-proxy`, `foot-server`).

## Deliberately excluded (secrets / personal data)

Never committed here: `~/.ssh`, `~/.config/gh/hosts.yml`,
`~/.config/opencode/secrets/`, `~/.config/opencode/service.json`,
`~/.config/monid/credentials.yaml`, browser profiles (`~/.config/BraveSoftware`),
keyrings (`~/.local/share/keyrings`), browse relay/browser tokens
(`~/.local/share/browse/*`), app data/databases for Brave, Obsidian, Proton,
Throne, Hex, OpenCode, Zed, LocalSend, `~/freellmapi/.env` (and other project
data), shell histories, Trash, and backups (`*.bak`). The Apple SF fonts are
included under `assets/fonts/families/`; see `assets/fonts/README.md`.

## Verification

```sh
./scripts/verify.sh
~/.config/quickshell/tools/doctor.sh
```

`scripts/verify.sh` checks that the expected commands, configs, wallpapers,
fonts, SDDM theme/config and services are present.

## Credits / upstream docs

The detailed Hyprland, Quickshell and apple-theme documentation is included
with the dotfiles and also visible after install:

- `~/.config/README.md`
- `~/.config/hypr/README.md`
- `~/.config/quickshell/README.md`
- `~/.config/apple-theme/README.md`


## Design theme: Skyglass — Azure Reverie

The desktop palette is named **Skyglass — Azure Reverie**: a vivid cobalt-sky
backdrop, near-black rounded floating panels, cloud-white typography, and a
soft periwinkle-blue accent with small pastel status colours. The palette is
centralized in
[`dotfiles/home/.config/apple-theme/tokens.json`](dotfiles/home/.config/apple-theme/tokens.json);
the generator applies it across Quickshell, Hyprland, Hyprlock, GTK, foot, Zed,
Neovim, and btop. To tune colours, edit the tokens file and run:

```sh
~/.config/apple-theme/apply.sh --reload
```

The existing Quickshell island already includes the collapsed clock pill,
launcher, control center, wallpaper carousel, power menu, tray, notification
history, Wi-Fi/Bluetooth panels, screenshots, recording, and monitor chooser.
See [the Quickshell guide](dotfiles/home/.config/quickshell/README.md) for
the controls and keybinds.

## Updating an installed setup

**First time only**, pull the updater itself into your existing checkout, then
apply the new desktop files:

```sh
cd /path/to/system-setup
git pull --ff-only origin main
bash scripts/update.sh
```

That first update installs the `system-setup-update` command and wires it into
**Settings → System**. From then on, open the Settings window with
**Super + Shift + S**, choose **System**, click **Check for Updates**, then
**Update Setup**. The updater opens a terminal so you can read its output and
enter your sudo password when required. It also reapplies committed local
changes when your checkout is already in sync with GitHub.

The installer is for a fresh install or full reconstruction. For an existing
checkout, use the update script instead:

```sh
# Check whether GitHub has new commits (does not install anything)
bash scripts/update.sh --check

# Pull GitHub changes and refresh desktop dotfiles/system configuration
bash scripts/update.sh

# Preview the update without changing the working tree or installed files
bash scripts/update.sh --dry-run

# Also reconcile apt packages, third-party apps, and user-level tools
bash scripts/update.sh --full
```

The updater fetches the configured Git upstream and uses a **fast-forward-only**
merge. It refuses to run when the repository has uncommitted changes or when
local and remote branches have diverged; it never resets, rebases, force-pushes,
or silently discards repository edits. The normal update refreshes desktop files,
wallpapers, SDDM and system configuration, then regenerates the shared theme,
restarts Quickshell, and runs verification. `--full` reruns all installer
stages, including packages and application installers.

Before replacing files under your home directory, `install.sh` backs them up
under `~/.system-setup-backup-<timestamp>/`. Changes you made directly in
`~/.config` are not automatically merged into Git; commit the corresponding
repo changes first, or copy your local edits back after reviewing the backup.

### Palette presets

The Appearance settings include a searchable palette picker: **Skyglass**,
**Ariadne**, **Catppuccin**, **Everblush**, **Everforest**, and **Gruvbox**.
Selecting a palette regenerates Quickshell, Hyprland, Hyprlock, GTK, foot, Zed,
Neovim, and btop themes. The choice is stored under
`~/.local/state/apple-theme/preset`, outside the tracked config, so setup
updates preserve it. From a terminal you can also run:

```sh
bash ~/.config/apple-theme/set-preset.sh gruvbox
```
