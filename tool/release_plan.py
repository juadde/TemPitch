#!/usr/bin/env python3
"""Says what a pipeline run publishes, from the branch or tag it runs for.

Prints key=value lines for $GITHUB_OUTPUT:
  level            none, alpha, beta, rc or stable
  build            build number of every platform
  tag              tag of the GitHub release (empty for none)
  package-version  version of the Linux packages, which sorts in order

Fails when a version tag does not match the version of pubspec.yaml.
"""

import argparse
import pathlib
import re
import sys

BRANCHES = {"refs/heads/develop": "alpha", "refs/heads/main": "beta"}
TAG = re.compile(r"refs/tags/v(\d+\.\d+\.\d+)(?:-rc\.(\d+))?")


def pubspec_version(text):
    match = re.search(r"^version:\s*(\d+\.\d+\.\d+)", text, re.M)
    if not match:
        raise ValueError("no x.y.z version in pubspec.yaml")
    return match.group(1)


def plan(event, ref, build, version):
    def result(level, suffix):
        # "~" sorts before the end of the version for dpkg, rpm and pacman's
        # vercmp ignores it: 1.0.0~rc.1 is older than 1.0.0.
        return {
            "level": level,
            "build": build,
            "tag": "" if level == "none" else f"v{version}" + (f"-{suffix}" if suffix else ""),
            "package-version": version + (f"~{suffix}" if suffix else ""),
        }

    if event != "push":
        return result("none", f"dev.{build}")
    if ref in BRANCHES:
        level = BRANCHES[ref]
        return result(level, f"{level}.{build}")
    match = TAG.fullmatch(ref)
    if not match:
        raise ValueError(f"{ref} is neither develop, main, vX.Y.Z nor vX.Y.Z-rc.N")
    if match.group(1) != version:
        raise ValueError(f"tag {ref.removeprefix('refs/tags/')} but pubspec.yaml has {version}")
    if match.group(2):
        return result("rc", f"rc.{match.group(2)}")
    return result("stable", "")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--event", required=True)
    parser.add_argument("--ref", required=True)
    parser.add_argument("--build", required=True)
    parser.add_argument("--pubspec", type=pathlib.Path, default="pubspec.yaml")
    args = parser.parse_args()
    try:
        version = pubspec_version(args.pubspec.read_text(encoding="utf-8"))
        result = plan(args.event, args.ref, args.build, version)
    except ValueError as error:
        print(f"::error::{error}", file=sys.stderr)
        return 1
    for key, value in result.items():
        print(f"{key}={value}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
