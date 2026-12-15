# Dotfiles

Version control for the desktop setup. The rest of `~/.config` (app caches,
Brave, Obsidian, OpenCode data and other personal folders) is intentionally
untracked; see `.gitignore`.

## Layout

```
apple-theme/   tokens.json -> generates the whole palette
hypr/          Hyprland (Lua config): appearance, keybinds, lock screen
quickshell/    the island: launcher, controls, notifications, clipboard
foot/          terminal (colours generated)
gtk-3.0/       GTK3 apps: Brave, file pickers (generated)
gtk-4.0/       GTK4 / libadwaita apps (generated)
fontconfig/    SF name aliases -> Inter / JetBrains Mono
nvim/          Neovim (palette generated)
zed/           Zed editor + Apple Dark/Light theme family (generated)
btop/          btop theme (generated)
```

One palette: `apple-theme/tokens.json`. Change it, then:

```sh
~/.config/apple-theme/apply.sh --reload
```

The theme report and design rationale are in `apple-theme/README.md`.
