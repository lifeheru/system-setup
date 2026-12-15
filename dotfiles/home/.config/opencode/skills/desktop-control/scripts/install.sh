#!/usr/bin/env bash
# Setup for the desktop-control skill. Idempotent — safe to re-run.
set -uo pipefail
ok() { printf '\033[32mOK\033[0m   %s\n' "$*"; }
bad() { printf '\033[31mFAIL\033[0m %s\n' "$*"; }
warn() { printf '\033[33mWARN\033[0m %s\n' "$*"; }

echo "== 1/4 packages =="
sudo apt-get install -y ydotool grim slurp tesseract-ocr python3-evdev || exit 1

echo "== 2/4 /dev/uinput access =="
# Prefer a uaccess ACL (applies to the active session, no re-login, no group).
# Fall back to Debian's documented path: membership of the input group.
echo 'KERNEL=="uinput", TAG+="uaccess", OPTIONS+="static_node=uinput"' \
  | sudo tee /etc/udev/rules.d/60-uinput-uaccess.rules >/dev/null
sudo udevadm control --reload-rules || warn "udevadm control failed"
sudo udevadm trigger /sys/class/misc/uinput 2>/dev/null \
  || sudo udevadm trigger --subsystem-match=misc || warn "udevadm trigger failed"
sudo modprobe uinput 2>/dev/null || true
sleep 0.3

if [ -w /dev/uinput ]; then
  ok "/dev/uinput writable by $(id -un)"
else
  warn "/dev/uinput not writable yet — adding $(id -un) to the input group"
  sudo usermod -aG input "$(id -un)"
  echo "     -> log out and back in (or reboot) once, then re-run this script"
fi

echo "== 3/4 ydotoold daemon =="
if [ -f /usr/lib/systemd/user/ydotool.service ]; then
  # Debian's unit; it listens on the default /tmp/.ydotool_socket
  systemctl --user enable --now ydotool.service 2>/dev/null \
    || systemctl --user restart ydotool.service
  ok "using packaged unit: /usr/lib/systemd/user/ydotool.service"
else
  mkdir -p ~/.config/systemd/user
  cat > ~/.config/systemd/user/ydotoold.service <<'EOF'
[Unit]
Description=ydotoold — uinput backend for ydotool

[Service]
ExecStart=/usr/bin/ydotoold --socket-path=%t/.ydotool_socket --socket-perm=0600
Restart=always
RestartSec=2

[Install]
WantedBy=default.target
EOF
  systemctl --user daemon-reload
  systemctl --user enable --now ydotoold.service
  ok "installed user unit ydotoold.service"
fi
systemctl --user reset-failed ydotool.service ydotoold.service 2>/dev/null || true

echo "== 4/4 verify =="
sleep 0.6
sock=""
for s in "${YDOTOOL_SOCKET:-}" "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/.ydotool_socket" /tmp/.ydotool_socket; do
  [ -n "$s" ] && [ -S "$s" ] && sock="$s" && break
done
[ -n "$sock" ] && ok "daemon socket: $sock" || bad "no ydotoold socket (systemctl --user status ydotool)"
[ -w /dev/uinput ] && ok "/dev/uinput writable" || bad "/dev/uinput not writable — re-login needed"
python3 -c 'import evdev' 2>/dev/null && ok "python-evdev" || warn "python-evdev missing (scroll falls back to keys)"

if [ -n "$sock" ] && [ -w /dev/uinput ]; then
  echo
  echo "Live test: moving the pointer by 1px..."
  cur=$("$(dirname "$0")/desktop" cursor)
  cx=${cur%,*}; cy=${cur#*, }
  YDOTOOL_SOCKET="$sock" ydotool mousemove --absolute -x "$cx" -y "$((cy+1))" \
    && ok "mouse injection works" \
    || bad "ydotool cannot reach the daemon"
fi
echo
echo "Next: $(dirname "$0")/desktop doctor"
