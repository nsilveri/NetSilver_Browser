#!/bin/bash
# Prepare a NetSilver release.   Usage: tools/make-release.sh 1.0.1
# Takes netsilver-batocera.tgz (the package in this repository), stamps it with the version and the updater,
# writes the three files a GitHub Release needs into dist/ and refreshes the package in the repository:
#   dist/netsilver-batocera.tgz   dist/netsilver-batocera.tgz.sha256   dist/version.txt
# Then create the Release on GitHub (tag v<version>) and attach those three files, see RELEASING.md.
set -e
VER=${1:?usage: make-release.sh <version, e.g. 1.0.1>}
case $VER in *[!0-9.]*|''|.*|*..*|*.) echo "version must look like 1.2.3" >&2; exit 1 ;; esac
HERE=$(cd "$(dirname "$0")" && pwd); REPO=$(dirname "$HERE")
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
tar xzf "$REPO/netsilver-batocera.tgz" -C "$W"
[ -f "$W/system/netsilver/nsfb" ] || { echo "the package has no system/netsilver/nsfb" >&2; exit 1; }
printf '%s\n' "$VER" > "$W/system/netsilver/version"
cp "$HERE/update.sh" "$W/system/netsilver/update.sh"; chmod 755 "$W/system/netsilver/update.sh"
mkdir -p "$REPO/dist"
(cd "$W" && tar czf "$REPO/dist/netsilver-batocera.tgz" --owner=0 --group=0 roms system)
(cd "$REPO/dist" && sha256sum netsilver-batocera.tgz > netsilver-batocera.tgz.sha256)
printf '%s\n' "$VER" > "$REPO/dist/version.txt"
# what is new: the "## <version>" section of CHANGELOG.md, without the leading "- " (shown in the update popup)
awk -v v="$VER" '/^## /{on=($2==v); next} on && NF {sub(/^[-*] */,""); print}' "$REPO/CHANGELOG.md" > "$REPO/dist/changelog.txt" 2>/dev/null || : > "$REPO/dist/changelog.txt"
cp "$REPO/dist/netsilver-batocera.tgz" "$REPO/netsilver-batocera.tgz"
echo "Release $VER ready in $REPO/dist:"; ls -l "$REPO/dist"; cat "$REPO/dist/netsilver-batocera.tgz.sha256"
