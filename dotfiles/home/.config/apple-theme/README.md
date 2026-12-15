# Desktop theme: Apple

One palette for the whole session. `apple-theme/tokens.json` is the source of
truth; every other config below is generated from it, so the island, the
terminal, GTK apps, Zed, Neovim and btop can never drift apart again.

```
apple-theme/tokens.json     colours, radii, type sizes, motion (edit this)
apple-theme/generate.py     writes every generated file
apple-theme/apply.sh        regenerate + reload Hyprland; --reload restarts the island
```

## Commands

```sh
~/.config/apple-theme/apply.sh              # regenerate, reload Hyprland
~/.config/apple-theme/apply.sh --reload     # also restart the island
~/.config/apple-theme/apply.sh --check      # CI-style drift check
python3 ~/.config/apple-theme/contrast.py   # WCAG audit of every text pair
```

Edit `tokens.json`, run `apply.sh`, and commit. Never edit a generated file:
it will be overwritten (each one starts with a generated-by line).

## What is generated

| App | File | Notes |
| --- | --- | --- |
| Hyprland | `hypr/conf/appearance.lua` | gaps, 14 px rounding, soft shadow, 1 px focus edge |
| Lock screen | `hypr/hyprlock.conf` | blurred desktop, centred clock, rounded field |
| Island | `quickshell/core/Theme.qml` | all colours, radii, text sizes, spring |
| Terminal | `foot/foot.ini` | JetBrains Mono 12, dark + light palettes |
| GTK 3/4 | `gtk-3.0/`, `gtk-4.0/` | Adwaita + palette/radius/font overrides |
| Zed | `zed/themes/apple.json` | full Apple Dark / Apple Light family, Xcode syntax |
| Neovim | `nvim/lua/foot/palette.lua` | read by `nvim/colors/foot.lua` |
| btop | `btop/themes/apple.theme` | `btop.conf` points at it |
| Fonts | `fontconfig/fonts.conf` | SF names → Inter, SF Mono → JetBrains Mono |

Hand-written companions: `hypr/conf/env.lua` (Qt uses the GTK platform theme),
`zed/settings.json` (Inter + JetBrains Mono, Apple Dark).

## Design decisions

- **Apple HIG, translated to Linux.** Semantic colour layers: background
  (`#000`), surface (`#1C1C1E`), raised controls (`#2C2C2E`), labels, separator.
  Apple system blue `#0A84FF` is the accent. Dark appearance is the default.
- **Contrast.** `#0A84FF` with white text is 3.65:1, below the 4.5:1 floor for
  small text. Filled controls therefore use `accentFill` `#0974DF` (4.59:1) and
  `accentHover` `#0A6FE3` (4.78:1). `accent` stays for icons, focus rings and
  non-text decoration; `accentReadable` `#3F9EFF` (6.11:1) is for blue text.
  Destructive fills use `dangerFill` (`#C7362D`, 5.26:1 with white) and
  destructive labels on normal buttons use `dangerText` (`#FF6961`, 4.94:1).
  `contrast.py` checks all 28 pairs; the light palette has its own darker
  secondary text and status colours for the same reason.
- **Radius.** 10 / 12 / 16 px for controls, cards and tiles; 28 px for the
  island pill; 14 px for windows. Concentric rather than uniformly round.
- **Type.** Inter 11–15 px in the island, GTK 11 pt, Zed 14/15 px, foot and
  Neovim JetBrains Mono at 12. SF Pro and New York are installed on this machine
  but are not selected: Apple's font licence does not cover this use, so Inter
  (SIL OFL) and JetBrains Mono stand in with matching metrics.
- **Materials.** Surfaces are solid. No blur or translucency in content; the
  only floating layer (the island) is opaque, so legibility never depends on
  the wallpaper.

## Light appearance

The island and Zed carry a light variant (`qs ipc call island setTheme light`).
GTK, foot, Neovim and btop are generated dark-only: Linux has no single system
appearance switch that all of them honour. Treat dark as the session theme;
light is available for screenshots and for the shell's own preview.

## Version control

This directory is a Git repository. Only the curated desktop setup is tracked
(see `.gitignore`); app caches, Brave, Obsidian, OpenCode data and other large
or personal folders stay untracked.

```sh
cd ~/.config
git status
git log --oneline
git diff
```
