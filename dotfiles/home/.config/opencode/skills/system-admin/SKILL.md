---
name: system-admin
description: "Use when changing the machine itself on Linux — installing, upgrading or removing packages with apt or Flatpak, enabling or fixing systemd services, reading privileged logs, adding users and groups, managing disks and mounts, kernel modules, firmware, drivers, boot, timezone, locale or the firewall. Covers this machine's privilege ladder (passwordless sudo when present, then a pkexec dialog through the running polkit agent), dry runs, backups, rollback and post-change verification. Not for authoring shell scripts (shell-scripting), the ~/.config repo layout (dotfiles), desktop GUI automation (desktop-control) or the generated theme (apple-theme)."
license: MIT
---

# System administration

Make the smallest privileged change that achieves the result, prove it worked, and
leave a way back. Say what will change before it changes. Never invent a destructive
command from memory — check the device, package or unit first.

## This machine

- Debian sid (`apt` 3.3.7, kernel `7.3.8+deb14`), Flatpak installed; no Snap.
- Wayland/Hyprland with `hyprpolkitagent` running, so `pkexec` shows a real
  authentication dialog on the user's screen.
- Passwordless sudo is configured for `heru` in
  `/etc/sudoers.d/90-heru-nopasswd` (full `ALL`), so `sudo -n` succeeds. The grant
  belongs to the account, not to the agent — anything running as `heru` inherits
  it. Revoke with `sudo rm /etc/sudoers.d/90-heru-nopasswd`.
- `heru` is in `sudo` and `docker`.
- User configs live in `~/.config` (Git repo). Generated theme files are owned by
  `apple-theme/apply.sh`; change `apple-theme/tokens.json`, never the outputs.

## Privilege ladder

Try these in order and say which rung you used.

1. **No auth — diagnostics.** `apt-cache policy`, `systemctl status`, `journalctl`,
   `df`, `lsblk`, `ss`, `lspci -k`, `dpkg -l`. Most questions stop here; do not
   escalate out of habit.
2. **Sudo.** Probe once with `sudo -n true`; on this machine it succeeds. Run
   `sudo -n -- <command>`. Never add `-S` and pipe a password.
3. **Polkit dialog.** `scripts/priv.sh <command> [args...]` — it probes sudo, then
   runs `pkexec`, which pops an authentication dialog. The dialog belongs to the
   user: tell them it is coming, keep the command short, and let them approve or
   dismiss it.
4. **Hand over.** If polkit is unavailable or dismissed, print the exact command for
   the user to run in their own terminal. Do not ask them to paste a password into
   chat.

Hard rules:

- Never ask for, echo, log, store or commit a password. Never write a sudoers
  rule unless the user explicitly asks for it in this session; show them the exact
  line and let them approve the pkexec dialog.
- Never run `curl … | sh` or an editor as root. No `pkexec sh -c` on downloaded
  content.
- One privileged command at a time, then verify. Don't chain five changes and hope.
- Explain before touching: what changes, why, how to undo, and whether a reboot or
  re-login is needed.

## Pre-flight

```sh
apt-get -s install <pkg>          # dry run: what would be fetched and changed
df -h /                           # enough space? a full root breaks dpkg
apt-cache policy <pkg>            # candidate version and repo, avoids surprises
systemctl status <unit> --no-pager
dpkg -l <pkg>                     # installed? which version?
```

Back up before editing anything under `/etc`:

```sh
cp -a /etc/<file> /etc/<file>.bak-$(date +%F)
```

## Packages (apt)

```sh
sudo -n apt-get update                    # refresh indexes only
sudo -n apt-get install -y <pkg>          # normal install
sudo -n apt-get remove <pkg>              # keep config files
sudo -n apt-get purge <pkg>               # remove config too — confirm intent
sudo -n apt-get upgrade -y                # safe upgrades; ask before full-upgrade on sid
sudo -n apt-mark hold <pkg>               # pin; `unhold` reverses
apt list --upgradable
```

- Prefer `apt-get` over `apt` for scripted/non-interactive runs; `apt` is for people.
- `-y` is fine for adding a package the user asked for. Do **not** add
  `--force-confnew`/`--force-confold` or `DEBIAN_FRONTEND=noninteractive` unless the
  user accepted overwriting config files; changing dpkg behaviour silently is how
  machines get broken.
- Removing a package: check reverse dependencies first (`apt-cache rdepends --installed <pkg>`).
- Do not `autoremove` in the same breath as an install; run it separately and show
  what it would delete.
- Flatpak: `flatpak install flathub <app-id>`, `flatpak update`, `flatpak list`.

## Services (systemd)

```sh
systemctl status <unit> --no-pager
sudo -n systemctl enable --now <unit>
sudo -n systemctl restart <unit>
sudo -n systemctl disable --now <unit>
sudo -n systemctl daemon-reload           # after editing a unit
journalctl -u <unit> -b -n 100 --no-pager # no root needed, usually
systemctl --user status <unit>            # user services need no sudo at all
```

- Prefer `--user` units for anything that belongs to the session; they need no
  privilege and survive updates better.
- Never `mask` a unit without saying so; it is stickier than `disable`.
- After editing `/etc/systemd/system/*.unit`, run `systemctl daemon-reload` and then
  `systemctl cat <unit>` to prove the file is the one being used.

## Users, groups, sessions

```sh
sudo -n adduser <name>
sudo -n usermod -aG <group> heru      # additive; -G alone removes other groups
groups heru
getent group <group>
```

Group changes need a fresh login to take effect — warn instead of pretending a
running session has them.

## Disks, mounts, kernel

```sh
lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINT,MODEL
df -hT
sudo -n mount -a                      # after editing /etc/fstab, validates it
findmnt --verify --verbose
```

- Before any `mkfs`, `dd` or partition change, print `lsblk -o NAME,SIZE,MODEL,SERIAL`
  and confirm the exact device with the user. One wrong letter erases a disk.
- Driver/firmware work: `lspci -k`, `dmesg`, `modprobe`, `apt-get install
  firmware-<vendor>`. Say whether a reboot is required; do not reboot without
  explicit consent.

## Firewall and network

Check what exists before writing rules — this machine has neither `ufw` nor `nft`
installed. Installing a firewall changes reachability, so describe the intended
policy and the way back before enabling anything.

## Verify and report

After each change, show:

1. the command and its exit status;
2. the new state (`apt-cache policy`, `systemctl is-active`, `findmnt`, `ss -tlnp`);
3. what to run to undo it (`apt-get install <pkg>=<old-version>`, `systemctl disable --now`,
   restore the `.bak` file plus `daemon-reload`);
4. whether re-login/reboot is needed.

If verification fails, stop and report — do not pile on more changes.

## Sudoers: the current grant and how to revoke

Active on this machine (installed 2026-12-13 after an explicit request):

```sh
# /etc/sudoers.d/90-heru-nopasswd, mode 0440, root:root
heru ALL=(ALL:ALL) NOPASSWD: ALL
```

Validate or revoke with:

```sh
sudo visudo -c
sudo rm /etc/sudoers.d/90-heru-nopasswd   # password prompts return immediately
```

Full `ALL` means any process running as `heru` can take root, including scripts
downloaded by other tools. If that is too broad later, replace it with a scoped
file naming only the commands actually needed (`apt-get`, `dpkg`, `systemctl`,
`flatpak`). Never put a password in this file — NOPASSWD needs none.

## Related skills

- Writing the automation itself: `shell-scripting`.
- Repo layout and machine bootstrap: `dotfiles`.
- GUI input, notifications, windows: `desktop-control`.
- Generated desktop theme: `apple-theme` / `~/.config/apple-theme/apply.sh`.
