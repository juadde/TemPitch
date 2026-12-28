#!/usr/bin/env python3
"""Finishes the images of the Google Play listing: the 512 px icon, and no
transparency in the others (Google refuses it in the feature graphic).

Run by `make store-images`, after screenshots/screenshots_test.dart. Needs
Pillow.
"""

import pathlib
import sys

from PIL import Image


def finish(base, icon):
    """Writes the icon and flattens the images of each language in base."""
    count = 0
    for folder in sorted(base.glob("*/images")):
        with Image.open(icon) as image:
            image.convert("RGBA").resize((512, 512), Image.Resampling.LANCZOS).save(
                folder / "icon.png", optimize=True)
        for path in [folder / "featureGraphic.png",
                     *sorted(folder.glob("phoneScreenshots/*.png"))]:
            with Image.open(path) as image:
                flat = image.convert("RGB")
            flat.save(path, optimize=True)
        count += 1
    return count


def main():
    root = pathlib.Path(__file__).resolve().parents[1]
    count = finish(root / "fastlane/metadata/android", root / "assets/icon/icon.png")
    print(f"Store images ready for {count} languages")
    return 0 if count else 1


if __name__ == "__main__":
    sys.exit(main())
