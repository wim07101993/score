#!/usr/bin/env bash
# Puts the instruments that scores are played back with in a folder.
#
#   scripts/sounds/download.sh [folder]
#
# The server's image is built with this as well, so this is the one place that
# says which release of the instruments is used.
set -euo pipefail

release=sounds-2
sha256=180bf433c8b4eb92585b1060a9e5ee6a77a27199958643ba39cea8e2c13a566e

folder="${1:-$(dirname "$0")/../../.sounds/instruments}"
archive="$(mktemp)"
unpacked=
trap 'rm -rf "$archive" "$unpacked"' EXIT

curl --fail --silent --show-error --location --output "$archive" \
  "https://github.com/wim07101993/score/releases/download/$release/sounds.tar.gz"
echo "$sha256  $archive" | sha256sum --check --quiet -

mkdir -p "$folder"

# Unpacked next to where they go, so that what is there already is only replaced
# by whole files.
unpacked="$(mktemp -d "$folder/.unpacked.XXXXXX")"
tar --extract --gzip --file "$archive" --directory "$unpacked"
instruments="$(cd "$unpacked" && ls)"
mv -f "$unpacked"/* "$folder"

# What an earlier release had and this one has not, but not what somebody else
# put in the folder.
downloaded="$folder/.downloaded"
if [ -f "$downloaded" ]; then
  while IFS= read -r file; do
    grep --quiet --line-regexp --fixed-strings -e "$file" <<< "$instruments" || rm -f "$folder/$file"
  done < "$downloaded"
fi
echo "$instruments" > "$downloaded"
echo "instruments of $release are in $folder"
