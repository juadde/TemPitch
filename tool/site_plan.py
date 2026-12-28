#!/usr/bin/env python3
"""Chooses the release served at each address of the web app.

Reads release tags, one per line, and prints "<level> <tag>" lines. A level
serves the newest release of its level or of a higher one: open testers are
never behind production. A level nothing reached yet serves the newest
release of all, so that no address is empty.
"""

import re
import sys

LEVELS = ["alpha", "beta", "rc", "stable"]
TAG = re.compile(r"v(\d+)\.(\d+)\.(\d+)(?:-(alpha|beta|rc)\.(\d+))?")


def key(tag):
    """Sorts tags as semantic versions; None for the other tags."""
    match = TAG.fullmatch(tag)
    if not match:
        return None
    major, minor, patch, level, number = match.groups()
    return (int(major), int(minor), int(patch),
            LEVELS.index(level or "stable"), int(number or 0))


def site(tags):
    known = sorted((k, tag) for tag in tags if (k := key(tag)))
    if not known:
        raise ValueError("no release yet")
    result = {}
    for rank, level in enumerate(LEVELS):
        reached = [tag for k, tag in known if k[3] >= rank]
        result[level] = reached[-1] if reached else known[-1][1]
    return result


def main():
    try:
        result = site(sys.stdin.read().split())
    except ValueError as error:
        print(f"::error::{error}", file=sys.stderr)
        return 1
    for level, tag in result.items():
        print(level, tag)
    return 0


if __name__ == "__main__":
    sys.exit(main())
