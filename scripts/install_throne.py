#!/usr/bin/env python3
"""Non-interactive Throne installer.

Mirrors the layout of the upstream throneproj/Throne install_linux.py script
(/opt/Throne + /usr/share/applications/Throne.desktop) without its curses UI,
so it can run from the unattended system-setup installer. Run with sudo.
"""
import json
import os
import shutil
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path
from platform import machine

REPO = "throneproj/Throne"
APPDIR = Path("/opt/Throne")
DESKTOPDIR = Path("/usr/share/applications")


def get_arch() -> str:
    arch = machine().lower()
    if arch in ("x86_64", "amd64"):
        return "amd64"
    if arch in ("arm64", "aarch64"):
        return "arm64"
    return arch


def install(src: Path, dest: Path, mode: int) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, dest)
    os.chmod(dest, mode)


def find_release():
    req = urllib.request.Request(
        f"https://api.github.com/repos/{REPO}/releases?per_page=30",
        headers={
            "User-Agent": "system-setup-installer",
            "Accept": "application/vnd.github+json",
        },
    )
    with urllib.request.urlopen(req, timeout=30) as response:
        releases = json.load(response)

    arch = get_arch()
    if arch not in ("amd64", "arm64"):
        sys.exit(f"Unsupported architecture: {arch}")

    for release in releases:
        if release.get("draft") or release.get("prerelease"):
            continue
        for asset in release.get("assets", []):
            name = asset.get("name", "").lower()
            if "linux" in name and f"{arch}.zip" in name:
                return release["tag_name"], asset["browser_download_url"]
    sys.exit("No Linux release asset found in the latest Throne releases")


def main() -> None:
    if os.geteuid() != 0:
        sys.exit("Run this script as root (sudo python3 install_throne.py)")

    version, url = find_release()
    print(f"Installing Throne {version} from {url}")

    with tempfile.TemporaryDirectory() as tmp:
        tmpdir = Path(tmp)
        zip_path = tmpdir / "Throne.zip"
        print("Downloading...")
        urllib.request.urlretrieve(url, zip_path)

        print("Unpacking...")
        with zipfile.ZipFile(zip_path) as archive:
            archive.extractall(tmpdir)

        desktop = f"""[Desktop Entry]
Version={version}
Name=Throne
GenericName=Proxy Manager
Comment=Qt based cross-platform GUI proxy configuration manager (backend: sing-box)
Exec={APPDIR}/Throne -appdata
Icon={APPDIR}/Throne.png
StartupWMClass=Throne
Terminal=false
Type=Application
Categories=Network;Application;
Keywords=proxy;vpn;network;privacy;
"""
        (tmpdir / "Throne.desktop").write_text(desktop)
        (tmpdir / "Version").write_text(version)

        if APPDIR.exists():
            shutil.rmtree(APPDIR)
        install(tmpdir / "Version", APPDIR / "Version", 0o644)
        for name in ("ThroneCore", "Throne"):
            install(tmpdir / "Throne" / name, APPDIR / name, 0o755)

        usr_src = tmpdir / "Throne" / "usr"
        if usr_src.is_dir():
            for path in usr_src.rglob("*"):
                if path.is_file():
                    rel = path.relative_to(usr_src)
                    install(path, APPDIR / "usr" / rel, 0o644)
        install(tmpdir / "Throne" / "Throne.png", APPDIR / "Throne.png", 0o644)

        DESKTOPDIR.mkdir(parents=True, exist_ok=True)
        install(tmpdir / "Throne.desktop", DESKTOPDIR / "Throne.desktop", 0o644)

    print(f"Throne {version} installed to {APPDIR}")


if __name__ == "__main__":
    main()
