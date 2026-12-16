#!/usr/bin/env bash
# Update an installed system-setup checkout from its tracked GitHub branch.
#
# Default: fast-forward Git, refresh desktop dotfiles/system assets, regenerate
# the shared palette, restart Quickshell, and run the read-only verifier.
# --full also reruns packages, third-party apps, and userland tool installers.

set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." >/dev/null 2>&1 && pwd)"
CHECK=0
FULL=0
DRY_RUN=0

usage() {
    cat <<'EOF'
Usage: bash scripts/update.sh [OPTIONS]

Options:
  --check       Fetch GitHub and report whether updates are available.
  --dry-run     Preview the install stage without changing the checkout.
  --full        Also reconcile apt packages, third-party apps, and user tools.
  -h, --help    Show this help.

Default update:
  1. Refuse uncommitted local repository changes.
  2. Fetch the configured upstream and fast-forward only (never force).
  3. Reinstall desktop dotfiles, wallpapers, SDDM and system config.
  4. Regenerate the Skyglass palette, restart Quickshell, and verify.

Existing home configuration is backed up by install.sh before replacement.
Use --full after changing packages, app versions, or userland tool installers.
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --check) CHECK=1 ;;
        --dry-run) DRY_RUN=1 ;;
        --full) FULL=1 ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'Unknown option: %s\n\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

command -v git >/dev/null 2>&1 || die "git is required."
[ "$(id -u)" -ne 0 ] || die "Run this as your normal user, not root."

git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1 ||
    die "This updater must live inside the cloned system-setup Git repository."

branch="$(git -C "$ROOT" branch --show-current)"
[ -n "$branch" ] || die "Detached HEAD: check out your setup branch before updating."

upstream="$(git -C "$ROOT" rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null || true)"
[ -n "$upstream" ] || die "No upstream is configured for '$branch'. Set one with: git branch --set-upstream-to=origin/$branch $branch"

log "Fetching updates for $branch from $upstream..."
git -C "$ROOT" fetch --prune

git -C "$ROOT" rev-parse --verify "$upstream^{commit}" >/dev/null 2>&1 ||
    die "The upstream '$upstream' could not be resolved after fetching."

read -r ahead behind <<<"$(git -C "$ROOT" rev-list --left-right --count "HEAD...$upstream")"
local_changes="$(git -C "$ROOT" status --porcelain --untracked-files=normal)"

if (( CHECK )); then
    if (( behind > 0 )); then
        log "$behind commit(s) available from GitHub."
    else
        log "The checkout is already up to date with $upstream."
    fi
    if (( ahead > 0 )); then
        warn "Your local branch is $ahead commit(s) ahead of $upstream; this updater will not push them."
    fi
    if [ -n "$local_changes" ]; then
        warn "The working tree has local changes. A real update will refuse to overwrite them."
        printf '%s\n' "$local_changes"
    fi
    exit 0
fi

[ -z "$local_changes" ] || {
    warn "Commit or stash local repository changes before updating:"
    printf '%s\n' "$local_changes"
    die "No files were changed."
}

if (( ahead > 0 && behind > 0 )); then
    die "Local and upstream branches have diverged. Reconcile them manually; this updater never rebases or force-pushes."
fi

# Handle preview mode before any merge or installer invocation. In particular,
# --dry-run --full must never fall through to a real install when Git is current.
if (( DRY_RUN )); then
    if (( behind > 0 )); then
        log "DRY RUN: would fast-forward $branch by $behind commit(s)."
    elif (( ahead > 0 )); then
        log "No GitHub commits are pending; local branch is $ahead commit(s) ahead."
    else
        log "The checkout is already up to date with $upstream."
    fi

    if (( FULL )); then
        log "DRY RUN: previewing all installer stages."
        bash "$ROOT/install.sh" --dry-run
    elif (( behind > 0 )); then
        log "DRY RUN: previewing the desktop refresh stage."
        bash "$ROOT/install.sh" --dry-run --skip-packages --skip-apps --skip-userland
    else
        log "No setup changes to apply."
    fi
    exit 0
fi

if (( behind > 0 )); then
    git -C "$ROOT" merge-base --is-ancestor HEAD "$upstream" ||
        die "The update is not a fast-forward. No merge was attempted."
    log "Fast-forwarding to $upstream..."
    git -C "$ROOT" merge --ff-only "$upstream"
else
    if (( ! FULL )); then
        if (( ahead > 0 )); then
            log "No GitHub updates. Local branch is $ahead commit(s) ahead; nothing was changed."
        else
            log "Already up to date. Use --full to rerun all installer stages anyway."
        fi
        exit 0
    fi
    log "No Git changes; rerunning all installer stages as requested."
fi

cd "$ROOT"
if (( FULL )); then
    log "Reapplying the full setup (packages, apps, user tools, desktop)..."
    bash "$ROOT/install.sh"
else
    log "Refreshing desktop configuration and system assets..."
    bash "$ROOT/install.sh" --skip-packages --skip-apps --skip-userland
fi

theme_apply="$HOME/.config/apple-theme/apply.sh"
if [ -x "$theme_apply" ]; then
    log "Regenerating the shared palette and restarting Quickshell..."
    "$theme_apply" --reload
fi

log "Running post-update verification..."
if ! bash "$ROOT/scripts/verify.sh"; then
    warn "The update completed, but one or more verification checks need attention."
fi

log "Update complete."
