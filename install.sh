#!/bin/bash
# Installs the latest MacIsland release into /Applications.
#
#   curl -fsSL https://raw.githubusercontent.com/usmankdesign/macisland-releases/main/install.sh | bash
set -euo pipefail

say() { printf '\033[1m%s\033[0m\n' "$1"; }
die() { printf '\033[31m%s\033[0m\n' "$1" >&2; exit 1; }

[ "$(uname -s)" = "Darwin" ] || die "MacIsland runs on macOS."
[ "$(uname -m)" = "arm64" ] || die "MacIsland needs a Mac with Apple silicon."
MAJOR=$(sw_vers -productVersion | cut -d. -f1)
[ "$MAJOR" -ge 14 ] || die "MacIsland needs macOS 14 Sonoma or later."

FEED="https://raw.githubusercontent.com/usmankdesign/macisland-releases/main/latest.json?t=$(date +%s)"
JSON=$(curl -fsSL "$FEED") || die "Couldn't reach the MacIsland release feed."
field() { printf %s "$JSON" | /usr/bin/python3 -c "import json,sys; print(json.load(sys.stdin)['$1'])" 2>/dev/null \
  || printf %s "$JSON" | sed -n "s/.*\"$1\" *: *\"\([^\"]*\)\".*/\1/p" | head -1; }
VERSION=$(field version); URL=$(field url); SHA=$(field sha256)
[ -n "$VERSION" ] && [ -n "$URL" ] && [ -n "$SHA" ] || die "The release feed is incomplete."

say "Downloading MacIsland ${VERSION}…"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
curl -fL --progress-bar -o "$WORK/MacIsland.zip" "$URL" || die "Download failed."
[ "$(shasum -a 256 "$WORK/MacIsland.zip" | cut -d' ' -f1)" = "$SHA" ] || die "The download was damaged. Try again."
ditto -x -k "$WORK/MacIsland.zip" "$WORK/app"
codesign --verify --strict "$WORK/app/MacIsland.app" 2>/dev/null || die "The app's signature is broken."

say "Installing into Applications…"
pkill -x MacIsland 2>/dev/null || true
sleep 1
rm -rf /Applications/MacIsland.app
ditto "$WORK/app/MacIsland.app" /Applications/MacIsland.app
xattr -dr com.apple.quarantine /Applications/MacIsland.app 2>/dev/null || true
open /Applications/MacIsland.app

say "MacIsland ${VERSION} is installed. Move the pointer to the notch to start."
echo "Your free trial lasts 3 days. Add a license key any time in MacIsland Settings › License."
