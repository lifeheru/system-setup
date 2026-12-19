#!/usr/bin/env bash
set -euo pipefail

sudo pacman -S --needed base-devel rustup pkgconf wayland wayland-protocols \
  libxkbcommon fontconfig freetype2 mesa grim slurp wl-clipboard hyprland

if ! rustup toolchain list | grep -q '^stable'; then
  rustup toolchain install stable
fi

rustup default stable
echo
echo "Dependencies installed. Build and run with: cargo run --release"
