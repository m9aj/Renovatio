#!/usr/bin/env python3
"""Emit static hardware and software info for System > This machine as JSON."""

import json
import os
import platform
import re
import shutil
import subprocess


def read_text(path):
    try:
        with open(path, "r", encoding="utf-8") as handle:
            return handle.read().strip()
    except OSError:
        return ""


def get_motherboard():
    vendor = read_text("/sys/class/dmi/id/board_vendor") or read_text("/sys/class/dmi/id/sys_vendor")
    name = read_text("/sys/class/dmi/id/board_name") or read_text("/sys/class/dmi/id/product_name")
    if vendor and name:
        if name.lower().startswith(vendor.lower()):
            return name
        return f"{vendor} {name}"
    return name or vendor


def get_graphics():
    if not shutil.which("lspci"):
        return ""
    try:
        res = subprocess.run(
            ["lspci", "-mm"],
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            timeout=3,
        )
        if res.returncode != 0:
            return ""
    except (OSError, subprocess.TimeoutExpired):
        return ""

    gpus = []
    for line in res.stdout.splitlines():
        if not any(tag in line for tag in ("VGA compatible controller", "3D controller", "Display controller")):
            continue
        fields = re.findall(r'"([^"]*)"', line)
        # lspci -mm fields: slot, class, vendor, device, ...
        if len(fields) >= 4:
            vendor, device = fields[2].strip(), fields[3].strip()
            name = device if device.lower().startswith(vendor.lower()) else f"{vendor} {device}".strip()
            if name and name not in gpus:
                gpus.append(name)
    return ", ".join(gpus)


def format_si_bytes(total_bytes):
    if total_bytes <= 0:
        return ""
    units = ["B", "KB", "MB", "GB", "TB", "PB"]
    value = float(total_bytes)
    idx = 0
    while value >= 1000.0 and idx < len(units) - 1:
        value /= 1000.0
        idx += 1
    return f"{value:.1f} {units[idx]}"


def get_disk_capacity():
    total = 0
    if shutil.which("lsblk"):
        try:
            res = subprocess.run(
                ["lsblk", "-b", "-d", "-n", "-o", "TYPE,RM,SIZE"],
                stdin=subprocess.DEVNULL,
                capture_output=True,
                text=True,
                timeout=3,
            )
            if res.returncode == 0:
                for line in res.stdout.splitlines():
                    parts = line.split()
                    if len(parts) >= 3 and parts[0] == "disk" and parts[1] == "0":
                        try:
                            total += int(parts[2])
                        except ValueError:
                            pass
        except (OSError, subprocess.TimeoutExpired):
            total = 0

    if total <= 0:
        try:
            total = shutil.disk_usage("/").total
        except OSError:
            total = 0

    return format_si_bytes(total)


def get_os_name():
    content = read_text("/etc/os-release")
    if not content:
        return "Linux"
    pretty = ""
    name = ""
    for line in content.splitlines():
        if line.startswith("PRETTY_NAME="):
            pretty = line.split("=", 1)[1].strip().strip('"')
        elif line.startswith("NAME="):
            name = line.split("=", 1)[1].strip().strip('"')
    return pretty or name or "Linux"


def get_hyprland_version():
    if not shutil.which("hyprctl"):
        return ""
    try:
        res = subprocess.run(
            ["hyprctl", "version", "-j"],
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            timeout=3,
        )
        if res.returncode == 0 and res.stdout.strip():
            data = json.loads(res.stdout)
            return data.get("tag") or data.get("version") or ""
    except (OSError, subprocess.TimeoutExpired, json.JSONDecodeError):
        pass

    try:
        res = subprocess.run(
            ["hyprctl", "version"],
            stdin=subprocess.DEVNULL,
            capture_output=True,
            text=True,
            timeout=3,
        )
        if res.returncode == 0:
            match = re.search(r"Hyprland\s+([^\s,]+)", res.stdout)
            if match:
                return match.group(1)
    except (OSError, subprocess.TimeoutExpired):
        pass
    return ""


def main():
    info = {
        "motherboard": get_motherboard(),
        "graphics": get_graphics(),
        "diskCapacity": get_disk_capacity(),
        "osName": get_os_name(),
        "firmwareVersion": read_text("/sys/class/dmi/id/bios_version"),
        "kernelVersion": f"Linux {platform.release()}",
        "hyprlandVersion": get_hyprland_version(),
    }
    print(json.dumps(info))


if __name__ == "__main__":
    main()
