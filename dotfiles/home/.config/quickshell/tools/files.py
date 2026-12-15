#!/usr/bin/env python3
"""files.py  -  filesystem helpers for the Files window.

    files.py list  /some/folder      print one JSON array of entries
    files.py trash /some/file        move it to ~/.local/share/Trash
    files.py devices                 list removable filesystems as JSON
    files.py mount /dev/sdXN         mount a removable filesystem with UDisks
    files.py eject /dev/sdX          unmount its volumes and safely power it off

Why a script instead of pure QML? Quickshell has no directory model, and
listing a folder with `ls` means parsing names that may contain spaces, tabs or
newlines. Python's os.scandir + json gives exact names and types, and the same
script can put a file in the trash the freedesktop way (files/ + info/*.trashinfo).

Only the Python standard library is used. `list` exits 1 with a readable message
on stderr when a folder can't be read, so the window can show it.
"""

import json
import os
import shutil
import subprocess
import sys
import time
import urllib.parse

HOME = os.path.expanduser("~")
TRASH = os.path.join(os.environ.get("XDG_DATA_HOME") or os.path.join(HOME, ".local", "share"),
                     "Trash")


def list_dir(path):
    """One JSON object per entry. Folders first is done in the QML side."""
    entries = []
    with os.scandir(path) as folder:
        for item in folder:
            try:
                stat = item.stat(follow_symlinks=False)
                # Follow symlinks only to decide whether Enter should navigate.
                is_dir = item.is_dir(follow_symlinks=True)
                entries.append({
                    "name": item.name,
                    "type": "dir" if is_dir else ("file" if item.is_file(follow_symlinks=True) else "other"),
                    "size": 0 if is_dir else stat.st_size,
                    "mtime": int(stat.st_mtime),
                    "link": item.is_symlink(),
                })
            except OSError:
                # A broken link, a file removed while we were reading, a
                # permission problem: show the name, don't fail the folder.
                entries.append({
                    "name": item.name,
                    "type": "other",
                    "size": 0,
                    "mtime": 0,
                    "link": item.is_symlink(),
                })
    json.dump(entries, sys.stdout, separators=(",", ":"))


def run(*command):
    """Run a system utility without a shell and turn failures into readable errors."""
    result = subprocess.run(command, text=True, capture_output=True)
    if result.returncode:
        raise RuntimeError(result.stderr.strip() or "Command failed: " + " ".join(command))
    return result.stdout.strip()


def removable_devices():
    """List mountable filesystems on removable / USB disks, mounted or not."""
    result = json.loads(run(
        "lsblk", "--json", "--tree", "--bytes", "--paths", "--output",
        "PATH,TYPE,FSTYPE,LABEL,SIZE,MOUNTPOINTS,RM,HOTPLUG,TRAN,MODEL"
    ))
    found = []

    def visit(disk, node):
        children = node.get("children") or []
        if children:
            for child in children:
                visit(disk, child)
            return

        # Only expose actual filesystems, not empty partitions or device-mapper
        # internals. A whole-disk filesystem is valid too.
        if not node.get("fstype") or node.get("type") not in ("part", "disk"):
            return
        mounts = node.get("mountpoints") or []
        mount = next((point for point in mounts if point), "")
        label = node.get("label") or ""
        model = disk.get("model") or ""
        found.append({
            "path": node["path"],
            "disk": disk["path"],
            "label": label,
            "name": label or model or os.path.basename(node["path"]),
            "mount": mount,
            "fstype": node["fstype"],
            "size": int(node.get("size") or 0),
        })

    for disk in result.get("blockdevices", []):
        if not (disk.get("rm") or disk.get("hotplug") or disk.get("tran") == "usb"):
            continue
        visit(disk, disk)

    found.sort(key=lambda item: (item["name"].casefold(), item["path"]))
    json.dump(found, sys.stdout, separators=(",", ":"))


def mount_device(path):
    run("udisksctl", "mount", "--block-device", path)
    mountpoint = run("findmnt", "--noheadings", "--raw", "--source", path, "--output", "TARGET")
    if not mountpoint:
        raise RuntimeError("The drive mounted, but its mount point could not be found")
    print(mountpoint)


def eject_device(path):
    """Unmount every mounted partition first, then ask UDisks to power it off."""
    result = json.loads(run("lsblk", "--json", "--tree", "--paths", "--output", "PATH,TYPE,MOUNTPOINTS", path))
    disks = result.get("blockdevices", [])
    if not disks:
        raise RuntimeError("Drive not found")
    mounted = []

    def collect(node):
        if node.get("type") in ("part", "disk"):
            points = [point for point in (node.get("mountpoints") or []) if point]
            if points:
                mounted.append(node["path"])
        for child in node.get("children") or []:
            collect(child)

    for disk in disks:
        collect(disk)
    for block in mounted:
        run("udisksctl", "unmount", "--block-device", block)
    run("udisksctl", "power-off", "--block-device", path)
    print("Drive safely ejected")


def unique_name(name):
    """a.txt -> a.txt, a (2).txt, a (3).txt ... if the trash already has it."""
    stem, dot, ext = name.rpartition(".")
    if not dot:
        stem, ext = name, ""
    n = 2
    candidate = name
    while (os.path.lexists(os.path.join(TRASH, "files", candidate)) or
           os.path.lexists(os.path.join(TRASH, "info", candidate + ".trashinfo"))):
        candidate = "%s (%d)%s%s" % (stem, n, dot, ext)
        n += 1
    return candidate


def trash(path):
    path = os.path.abspath(path)
    if not os.path.lexists(path):
        raise FileNotFoundError(path)

    files_dir = os.path.join(TRASH, "files")
    info_dir = os.path.join(TRASH, "info")
    os.makedirs(files_dir, exist_ok=True)
    os.makedirs(info_dir, exist_ok=True)

    name = unique_name(os.path.basename(path.rstrip("/")))
    info_file = os.path.join(info_dir, name + ".trashinfo")

    # Written first, like gio: if the move fails, remove it again.
    with open(info_file, "w", encoding="utf-8") as handle:
        handle.write("[Trash Info]\n")
        handle.write("Path=" + urllib.parse.quote(path) + "\n")
        handle.write("DeletionDate=" + time.strftime("%Y-%m-%dT%H:%M:%S") + "\n")

    try:
        shutil.move(path, os.path.join(files_dir, name))
    except Exception:
        try:
            os.unlink(info_file)
        except OSError:
            pass
        raise


def main():
    if len(sys.argv) < 2:
        sys.stderr.write("usage: files.py list|trash|devices|mount|eject [PATH]\n")
        return 2
    action = sys.argv[1]
    path = sys.argv[2] if len(sys.argv) > 2 else ""
    try:
        if action == "list" and path:
            list_dir(path)
        elif action == "trash" and path:
            trash(path)
        elif action == "devices" and not path:
            removable_devices()
        elif action == "mount" and path:
            mount_device(path)
        elif action == "eject" and path:
            eject_device(path)
        else:
            sys.stderr.write("usage: files.py list|trash|devices|mount|eject [PATH]\n")
            return 2
    except OSError as error:
        sys.stderr.write(error.strerror or str(error))
        return 1
    except Exception as error:  # never dump a traceback into the window
        sys.stderr.write(str(error))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
