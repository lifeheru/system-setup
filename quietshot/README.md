# QuietShot

A small screenshot utility for **Arch Linux + Hyprland**, built with **GPUI**.

Three capture actions in one compact window:

- **Select area** — uses slurp to choose a region, then grim to capture it.
- **Full screen** — captures every output with grim.
- **Active window** — reads the focused window geometry from hyprctl, then captures it with grim.
- Copies the resulting PNG to the Wayland clipboard with wl-copy when available.
- Saves images to ~/Pictures/QuietShot/.

## Install on Arch Linux

Run the included installer:

    chmod +x install-arch.sh
    ./install-arch.sh

Then build and run:

    cargo run --release

The first build downloads and compiles GPUI and its dependencies.

## Notes

- Run inside a Hyprland Wayland session.
- grim, slurp, and hyprctl are required for their respective actions.
- wl-copy is optional.
- Active-window capture uses Hyprland's active-window geometry.
- GPUI is pre-1.0; this project targets GPUI 0.3.

## Design

The UI follows the Apple Design Skill's cross-platform principles: clarity, restraint, hierarchy, and comfortable pointer targets, adapted for Linux rather than copying macOS window chrome.

Design reference: https://github.com/dickwu/apple-design-skill
GPUI: https://github.com/zed-industries/gpui
