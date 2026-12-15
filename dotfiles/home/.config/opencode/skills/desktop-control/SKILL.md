---
name: desktop-control
description: >-
  See and operate the user's real desktop: screenshot any window or region,
  read it with OCR, then drive it with the real mouse and keyboard (click,
  type, drag, scroll, keyboard shortcuts) and manage windows (focus, move,
  resize, fullscreen, close, workspaces). Use whenever a task means operating
  or testing a GUI app — clicking through a settings panel, filling a form in a
  native app, checking that an app reacts to input, reading text off the
  screen, or verifying desktop notifications / toasts / panels / status bars /
  layer surfaces (including quickshell, waybar and similar shells) — and
  anything that says "touch", "click", "drag", "move the window", "type into
  that app", "test the notification" or "check that the UI works". Not for web
  pages inside a browser tab — the browser tools are better there.
metadata:
  platform: linux-wayland-hyprland
  requires: ydotool, ydotoold, grim, slurp, tesseract, hyprctl
---

# Desktop control (Wayland / Hyprland)

All actions go through `scripts/desktop` in this skill directory. Run
`scripts/desktop` with no arguments to see every subcommand.

## The loop: look, act, verify

Never act blind. Every action follows the same three steps.

1. **Look** — `scripts/desktop shot` (whole screen), `shot -w` (active window),
   or `see -w` to get the same image already run through OCR as text.
2. **Act** — move the cursor and click, or type, or send a shortcut.
3. **Verify** — take another screenshot and compare. A command exiting `0`
   proves nothing: `ydotool` only says "events were written", not "the app
   reacted". If the screen did not change, the action failed.

Batch related steps into one shell call (`scripts/desktop move 640 480 &&
scripts/desktop click && sleep 0.4 && scripts/desktop see`) to save round
trips, but always end with a verify.

## Reading the screen

- `see` gives OCR text plus the image path. Quote the path when showing the
  user the picture.
- OCR is lossy on small text, dark themes and icons. When OCR is unclear,
  fall back to reading the image itself.
- `windows` lists every window as JSON: `class`, `title`, `at`, `size`,
  `workspace`, `floating`, `address`. Use it to find geometry for a
  region screenshot: `shot -g 100,200,800,600`.
- `active` is the focused window only.

## Mouse

Cursor position is global layout coordinates, origin top-left of the
leftmost monitor. `scripts/desktop cursor` prints where it is now, so you can
put it back afterwards.

`move` passes logical coordinates and converts them for the virtual uinput
device, which reports a different absolute range (a 2× factor here). The factor
is measured once by `calibrate` and cached; if the pointer lands off-target
after a monitor or scale change, run `calibrate` again.

- `move X Y` — absolute move.
- `click [left|right|middle] [X Y]` — optional coordinates are a move first.
- `double` / `triple` — repeat clicks in place.
- `drag X1 Y1 X2 Y2` — press, move in steps, release. Use it for sliders and
  window moving; jump straight to the target for selection drags.
- `scroll N` — positive is down.

Clicking is the last resort for focus: prefer `key` shortcuts and the app's
own keyboard navigation, which is far less brittle than pixel targets.

## Keyboard

- `type "text"` — literal text, newlines become Enter presses. Send it to the
  window you have verified is focused; check `active` first when unsure.
- `key ctrl+shift+t` — any combination: `super`, `ctrl`, `alt`, `shift`,
  plus a key name (`a`–`z`, `0`–`9`, `return`, `tab`, `esc`, `space`,
  `backspace`, `delete`, `up`, `down`, `left`, `right`, `home`, `end`,
  `pageup`, `pagedown`, `f1`–`f12`, punctuation by name: `comma`, `dot`,
  `slash`, `minus`, `equal`, `semicolon`, `apostrophe`, `grave`).
- Multiple keys without modifiers: `key esc` then `key return` in sequence.

## Windows

`win` subcommands act on the focused window using **your own Hyprland
keybinds** (looked up at runtime from `hyprctl -j binds`), so they behave
exactly as if you pressed the keys:

`win move left|right|up|down`, `win close CLASS`, `win fullscreen`,
`win float`, `win focus CLASS_OR_TITLE`, `win list`, `win here` (class/title/
geometry of the focused window), `win ws [N|prev]` (switch workspace; no
argument reports the current one), `win send N` (send the focused window to
workspace N).

`win ws` and `win send` derive the key from your binds and then **verify** that
the compositor actually landed on the requested workspace, so a stale or
missing bind reports an error instead of pretending to work.

Because they replay keybinds, they need the window to be focused and no
dialogs or grabs in the way. If a `win` command does nothing, check `active`
first, then fall back to the mouse.

`win resize DIR` enters and leaves a resize submap automatically (this config
uses ALT+R with H/J/K/L and arrows), so it never leaves you stuck in a submap.

**Focus follows the mouse on this machine** (`input:follow_mouse = 1`): merely
moving the pointer over another window changes what is focused. So after any
`move`, `click` or `drag`, re-read `active` before sending keys that do
something destructive — a stray drag across another window is enough to
redirect a following `win close` to the wrong app.

`win close` therefore refuses to run without a target and re-checks the
focused window right before the key: use `win close CLASS_OR_TITLE`, never a
blind close. (`--force` exists but should stay unused.)

`launch CMD` starts an app (`launch firefox`, `launch code .`) and returns
immediately; poll `windows` until it appears instead of assuming.

## Notifications, bars and panels (layer surfaces)

Toasts, bars and panels are **layer surfaces, not windows** — they never appear
in `windows`. Use `layers` to list them: namespace, geometry, pid.

Testing a notification is a geometry assertion, not a guess:

1. `layers` before — note the toast surface, e.g. `qs-notifications` at
   `1526,56 380x1` (height 1 = nothing showing).
2. `notify "text" "title"` (or trigger the app's own notification).
3. `layers` again while it is visible — the surface grows, e.g. `380x92`.
4. After the timeout it shrinks back to `380x1`.

That before/after geometry is the evidence to report. Screenshot + `see` the
surface region as a second check for the text and styling, cropping with
`shot -g X,Y,W,H` from the geometry `layers` gave you. Mind the timeout: toasts
often disappear in a few seconds, so capture before sleeping.

The notification daemon can be confirmed with
`busctl --user list | grep -i notif`.

## Safety rules

- Ask before anything irreversible or outward-facing: sending messages,
  deleting files, buying, submitting forms, closing a window with unsaved
  work. Read the screenshot before clicking confirm buttons.
- Never type into a window you have not identified with `active` or a
  screenshot.
- Do not click through permission dialogs or password prompts; ask the user
  to complete them.
- Restore the cursor position when you are done moving it around.
- One action at a time for anything destructive; no blind keyboard macros
  into an app you cannot see.

## If it does not work

- `cursor` does not move after `move` → `ydotoold` is not running, or
  `/dev/uinput` is not writable. Run `scripts/desktop doctor`.
- The cursor moves but clicks land elsewhere → scaling: Hyprland coordinates
  are logical; `ydotool` absolute coordinates are in the uinput device's
  range. `doctor` reports both.
- Keys arrive with the wrong characters → wrong layout for `ydotool type`;
  use `key` with explicit keycodes instead.
- Nothing shows on screen → the window may be on another workspace; check
  `windows` for `workspace.name` and `win ws N`.
