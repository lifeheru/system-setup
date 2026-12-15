---
name: dotfiles
description: "Use when setting up or cleaning up a dotfiles repo — choosing chezmoi, GNU Stow or a bare Git repo, templating per OS and machine, keeping secrets out with age encryption or password managers, run_once/run_onchange bootstrap scripts, one-command setup on a new Mac, Linux box or GitHub Codespace, and testing dotfiles in a container."
license: MIT
---

# Dotfiles

Make the agent build a dotfiles repo that sets up a new machine with one command, adapts to macOS,
Linux and WSL without forks of the same file, never commits a secret, and can be re-applied safely
at any time.

## When to Use This Skill
- Turning a scattered `~/.zshrc`, `~/.gitconfig` and editor config into a versioned repo
- Bootstrapping a new laptop, server or Codespace from a single command
- Sharing one config between a work Mac and a personal Linux box with small differences
- Storing API tokens, SSH config or `.npmrc` auth without putting plaintext in Git
- Migrating from a symlink farm (Stow, custom `install.sh`) to chezmoi, or the reverse

Shell script quality (strict mode, quoting, ShellCheck): `shell-scripting`. Project-level dev
environments: `devcontainers`. Secret managers in general: `secrets-management`.

## Choose a Tool
| Approach | Pick it when | Trade-off |
|----------|--------------|-----------|
| chezmoi | Several OSes/machines, templates, secrets, install scripts | Files are copies; edit via `chezmoi edit` or re-add |
| GNU Stow | One OS, files identical everywhere, you like symlinks | No templating or secrets; conflicts with existing files |
| Bare Git repo | Zero extra tools, single machine type | Every difference is a branch or a shell `if`; easy to commit secrets |

Default to chezmoi for anything beyond one machine.

## chezmoi Workflow
1. Install and start: `sh -c "$(curl -fsLS get.chezmoi.io)" -- init` (or `brew install chezmoi`).
2. Adopt files: `chezmoi add ~/.zshrc ~/.gitconfig ~/.config/nvim`; add secrets with
   `chezmoi add --encrypt ~/.ssh/config`.
3. Edit through chezmoi: `chezmoi edit ~/.zshrc`, preview `chezmoi diff`, write `chezmoi apply`.
4. Commit from the source dir: `chezmoi cd`, `git add -A && git commit && git push`.
5. New machine: `sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply $GITHUB_USERNAME`.
6. Keep machines in sync: `chezmoi update` (pull + apply).

Source names encode attributes: `dot_zshrc` → `~/.zshrc`, `private_dot_ssh/` (mode 0700),
`executable_dot_local/bin/…`, `encrypted_…`, and `.tmpl` for templates.

## Templates and Machine Data
```toml
# .chezmoi.toml.tmpl — rendered once by `chezmoi init`, prompts only for missing values
{{- $email := promptStringOnce . "email" "Git email" -}}
{{- $work := promptBoolOnce . "work" "Is this a work machine" -}}
encryption = "age"
[age]
    identity = "{{ .chezmoi.homeDir }}/.config/chezmoi/key.txt"
    recipient = "age1replace-with-your-public-key"
[data]
    email = {{ $email | quote }}
    work = {{ $work }}
```
```gitconfig
# dot_gitconfig.tmpl
[user]
    name = Ada Lovelace
    email = {{ .email }}
{{- if eq .chezmoi.os "darwin" }}
[credential]
    helper = osxkeychain
{{- end }}
[include]
    path = ~/.gitconfig.local      # untracked, machine-only overrides
```
```text
# .chezmoiignore — templated; paths are target paths
README.md
{{ if ne .chezmoi.os "darwin" }}
Library/
.config/karabiner/
{{ end }}
{{ if not .work }}
.config/work-vpn/
{{ end }}
```
Useful variables: `.chezmoi.os`, `.chezmoi.arch`, `.chezmoi.hostname`, `.chezmoi.osRelease.id`
(Linux distro). Check what chezmoi sees with `chezmoi data`.

## Secrets
- Generate an age key once: `chezmoi age-keygen --output ~/.config/chezmoi/key.txt`; store the
  key in your password manager, never in the repo.
- Or don't store secrets at all and read them at apply time from a password manager:
  `{{ onepasswordRead "op://Personal/npm/token" }}`, `{{ (bitwarden "item" "npm").login.password }}`,
  `{{ pass "npm/token" }}`.
- Run a secret scanner on the repo (`gitleaks detect --source .`) before the first public push.

## Bootstrap Scripts
```bash
# run_onchange_before_install-packages.sh.tmpl
#!/bin/bash
set -euo pipefail
{{ if eq .chezmoi.os "darwin" -}}
# Brewfile hash: {{ include "Brewfile" | sha256sum }}
brew bundle --file="{{ .chezmoi.sourceDir }}/Brewfile"
{{ else if eq .chezmoi.os "linux" -}}
sudo apt-get update && sudo apt-get install -y ripgrep fzf zsh
{{ end -}}
```
`run_once_` scripts run once per unique content; `run_onchange_` re-runs when the rendered content
changes (hence the hash comment); scripts run in alphabetical order and must be idempotent.
List `Brewfile` in `.chezmoiignore` so it isn't copied into `~`.

## GNU Stow and Bare Repo
```bash
# Stow: one directory per package, files named like the target; dot- prefix with --dotfiles
cd ~/dotfiles && stow -n -v --dotfiles -t ~ zsh git nvim    # dry run first
stow -v --dotfiles -t ~ zsh git nvim
stow -R -t ~ nvim                                            # restow after renames

# Bare repo: the work tree is $HOME itself
git init --bare "$HOME/.dotfiles"
alias dot='git --git-dir=$HOME/.dotfiles --work-tree=$HOME'
dot config status.showUntrackedFiles no
dot add ~/.zshrc && dot commit -m "Add zshrc"
```
`stow --adopt` moves existing files into the package, overwriting the repo copy; run it only on a
clean Git tree and review `git diff` afterwards.

## Codespaces and Devcontainers
Enable your dotfiles repo in GitHub settings; Codespaces clones it and runs the first of
`install.sh`, `install`, `bootstrap.sh`, `bootstrap`, `script/bootstrap`, `setup.sh`, `setup`,
`script/setup`. With chezmoi, make `install.sh` run the get.chezmoi.io one-liner with
`init --apply --source="$(pwd)"`, and keep it non-interactive (use `promptStringOnce` defaults or
`--promptString` flags).

## Rules
- Never commit plaintext tokens, private keys, or `~/.ssh/id_*`; encrypt or fetch at apply time.
- Keep one file per concern with templated differences; don't maintain `zshrc-mac` and `zshrc-linux`.
- Make every script idempotent and safe to re-run; use `set -euo pipefail`.
- Keep machine-local overrides (`~/.gitconfig.local`, `~/.zshrc.local`) untracked and sourced if present.
- Preview with `chezmoi diff` before `chezmoi apply` on a machine with local edits.

## Common Mistakes
- **Edits to `~/.zshrc` disappear.** The file is managed; edit with `chezmoi edit` or run
  `chezmoi re-add` before the next apply.
- **New machine hangs on prompts in CI or Codespaces.** Interactive `promptString`; use the
  `...Once` variants with defaults or pass `--promptString email=...`.
- **Script never re-runs after changing the package list.** It's `run_once_`; switch to
  `run_onchange_` with a hash of the list.
- **Stow "existing target is neither a link nor a directory".** A real file is in the way; back it
  up, or `--adopt` on a clean tree.
- **Lost the age key.** Encrypted files are unrecoverable; keep the key in a password manager.

## Verify
```bash
chezmoi doctor                      # tools, config and encryption all found
chezmoi apply --dry-run --verbose   # what would change
chezmoi verify && echo "target matches source"
docker run --rm -it -e GITHUB_USERNAME ubuntu:24.04 bash -c \
  'apt-get update && apt-get install -y curl git && sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply "$GITHUB_USERNAME"'
```
- Run `shellcheck` on rendered scripts (`chezmoi execute-template < run_onchange_…tmpl | shellcheck -`).

## Local note (this machine)

`~/.config` is already a plain Git repo with a whitelist `.gitignore`: it tracks
`apple-theme/`, `hypr/`, `quickshell/`, `foot/`, `nvim/`, `zed/`, `btop/`,
`gtk-3.0/`, `gtk-4.0/`, `fontconfig/` and `opencode/skills/`. Caches, browsers,
editor databases and `*.bak` files stay untracked.

Do not migrate to chezmoi or Stow unless asked. Improve this repo in place: add a
`bootstrap.sh` for a new machine and per-host overrides only where the setup
actually differs. The theme is generated from `apple-theme/tokens.json`, so a
fresh machine only needs the repo plus `apply.sh`.
