# Apple fonts are not included in this repository

The original PC has these proprietary Apple font families installed in
`~/.local/share/fonts/` (about 566 MB total):

- `New York`
- `SF Compact`
- `SF Mono`
- `SF Multilingual Extensions`
- `SF Pro`

They are not committed here because of their size and licensing. They are also
not required for the look of the desktop: `~/.config/fontconfig/fonts.conf`
maps `SF Pro*`, `SF UI*`, `system-ui` and `sans-serif` to **Inter**, and
`SF Mono`/`SFMono-Regular`/`monospace` to **JetBrains Mono** (installed from
the distro packages `fonts-inter` / `fonts-jetbrains-mono` on Debian and
`inter-font` / `ttf-jetbrains-mono` on Arch).

To restore the exact font files on the new machine, copy the directories above
from the old machine into `~/.local/share/fonts/` and run:

```sh
fc-cache -f
```

The original machine's fonts came from `SFWindows.27.0.1789118100.zip`.
