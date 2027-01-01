#!/usr/bin/env bash
# Starts the installed app on a virtual screen and checks that it stays open
# and draws its interface. Takes a screenshot.
#
# Usage: linux_launch_test.sh <package.deb> <screenshot.png>
#
# It installs packages as root: run it in a throwaway container of the Debian
# or Ubuntu version to test. `make linux-launch-test` does that.
set -euo pipefail

package=$(realpath "$1")
screenshot=$2
work=$(mktemp -d)

export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
# The app first and alone: its package must bring everything it needs.
apt-get install -y -qq "$package" > "$work/apt.log" 2>&1 || { cat "$work/apt.log"; exit 1; }
apt-get install -y -qq xvfb dbus-x11 imagemagick > "$work/apt.log" 2>&1 || { cat "$work/apt.log"; exit 1; }

export HOME="$work/home" XDG_RUNTIME_DIR="$work/run" DISPLAY=:99
mkdir -p "$HOME"
mkdir -p -m 700 "$XDG_RUNTIME_DIR"

Xvfb "$DISPLAY" -screen 0 1280x800x24 > "$work/xvfb.log" 2>&1 &
trap 'kill $(jobs -p) 2> /dev/null || true' EXIT
for _ in $(seq 20); do
  [ -S /tmp/.X11-unix/X99 ] && break
  sleep 0.5
done

dbus-run-session -- tempitch > "$work/app.log" 2>&1 &
app=$!

fail() {
  echo "::error::$1"
  cat "$work/app.log"
  exit 1
}

# An empty screen or window has a few colours at most, the interface hundreds.
colors=0
for _ in $(seq 30); do
  sleep 1
  kill -0 "$app" 2> /dev/null || { status=0; wait "$app" || status=$?; fail "The app stopped by itself (exit code $status)"; }
  import -window root "$screenshot"
  colors=$(identify -format '%k' "$screenshot")
  [ "$colors" -lt 100 ] || break
done
[ "$colors" -ge 100 ] || fail "The app shows nothing ($colors colours on the screen)"

# Still there once started, with its final screen in the picture.
sleep 5
kill -0 "$app" 2> /dev/null || fail "The app stopped shortly after it started"
import -window root "$screenshot"
echo "The app runs: $colors colours on the screen"
cat "$work/app.log"
