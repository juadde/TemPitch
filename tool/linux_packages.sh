#!/usr/bin/env bash
# Makes the .deb, .rpm and Arch Linux packages of the Linux bundle
# (flutter build linux --release) into dist/. Needs nfpm
# (https://nfpm.goreleaser.com).
#
# Environment:
#   VERSION  version of the packages (default: the one of pubspec.yaml)
#   RELEASE  build number (default: 1)
set -euo pipefail
cd "$(dirname "$0")/.."

export RELEASE="${RELEASE:-1}"
default_version=$(sed -n 's/^version: *\([0-9.]*\).*/\1/p' pubspec.yaml)
version="${VERSION:-$default_version}"
mkdir -p dist

VERSION="$version" nfpm package -f linux/packaging/nfpm.yaml -p deb -t dist/tempitch-linux-amd64.deb
VERSION="$version" nfpm package -f linux/packaging/nfpm.yaml -p rpm -t dist/tempitch-linux-x86_64.rpm
# pacman has no "~", but sorts 1.0.0rc.1 before 1.0.0.
VERSION="${version//\~/}" nfpm package -f linux/packaging/nfpm.yaml -p archlinux -t dist/tempitch-linux-x86_64.pkg.tar.zst
ls -l dist
