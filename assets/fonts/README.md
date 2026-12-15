# Apple SF fonts

The original PC's Apple font families are included in this repository under
`families/` (about 573 MB total, 155 files):

- `SF Pro` (309 MB)
- `SF Compact` (252 MB)
- `SF Mono` (1.2 MB)
- `New York` (7.4 MB)
- `SF Multilingual Extensions` (2.7 MB)

`install.sh` copies them into `~/.local/share/fonts/` and runs `fc-cache -f`.
To install them manually:

```sh
mkdir -p ~/.local/share/fonts
cp -a assets/fonts/families/. ~/.local/share/fonts/
fc-cache -f
```

`~/.config/fontconfig/fonts.conf` still maps `SF Pro*`, `SF UI*`, `system-ui`
and `sans-serif` to **Inter**, and `SF Mono`/`SFMono-Regular`/`monospace` to
**JetBrains Mono**, so apps keep consistent fallbacks if a specific Apple
family is missing.

The original files came from `SFWindows.27.0.1789118100.zip`. They are Apple
proprietary fonts, kept in this private repository for personal backup only;
do not redistribute them.
