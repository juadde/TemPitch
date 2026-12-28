#!/usr/bin/env python3
"""Checks the Google Play listing against the limits of the store.

Usage: python3 tool/check_store_listing.py [fastlane/metadata/android]
"""

import pathlib
import struct
import sys

LIMITS = {
    "title.txt": 30,
    "short_description.txt": 80,
    "full_description.txt": 4000,
    "changelogs/default.txt": 500,
}
IMAGES = {"icon.png": (512, 512), "featureGraphic.png": (1024, 500)}
SCREENSHOTS = range(2, 9)
SCREENSHOT_SIZE = (1080, 1920)


def png(path):
    """((width, height), has an alpha channel) of a PNG file."""
    header = path.read_bytes()[:26]
    if header[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("not a PNG file")
    return struct.unpack(">II", header[16:24]), header[25] in (4, 6)


def check(base):
    """The problems found, one per line."""
    errors = []
    folders = sorted(path for path in base.glob("*") if path.is_dir())
    if not folders:
        return [f"{base}: no listing"]
    for folder in folders:
        for name, limit in LIMITS.items():
            path = folder / name
            text = path.read_text(encoding="utf-8").strip() if path.is_file() else ""
            if not text:
                errors.append(f"{path}: missing or empty")
            elif len(text) > limit:
                errors.append(f"{path}: {len(text)} characters, limit {limit}")
        screenshots = sorted((folder / "images/phoneScreenshots").glob("*.png"))
        if len(screenshots) not in SCREENSHOTS:
            errors.append(f"{folder}: {len(screenshots)} screenshots, 2 to 8 expected")
        expected = {folder / "images" / name: size for name, size in IMAGES.items()}
        expected |= dict.fromkeys(screenshots, SCREENSHOT_SIZE)
        for path, size in expected.items():
            if not path.is_file():
                errors.append(f"{path}: missing")
                continue
            actual, alpha = png(path)
            if actual != size:
                errors.append(f"{path}: {actual[0]} x {actual[1]}, expected {size[0]} x {size[1]}")
            if alpha and path.name != "icon.png":
                errors.append(f"{path}: transparency is not accepted, run make store-images")
    return errors


def main():
    base = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "fastlane/metadata/android")
    errors = check(base)
    for error in errors:
        print(f"::error::{error}")
    if not errors:
        print("Store listing OK")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
