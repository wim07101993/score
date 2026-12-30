#!/usr/bin/env bash
# Puts the instruments that scores are played back with in a folder.
#
#   scripts/sounds/download.sh [folder]
#
# The server's image is built with this as well, so this is the one place that
# says which release of the instruments is used.
set -euo pipefail

release=sounds-1
sha256=d0cfd365500a9cbb744942f961891b093c87182fd798a67c7ffa6521391bb1ee

folder="${1:-$(dirname "$0")/../../.sounds/instruments}"
archive="$(mktemp)"
trap 'rm -f "$archive"' EXIT

curl --fail --silent --show-error --location --output "$archive" \
  "https://github.com/wim07101993/score/releases/download/$release/sounds.tar.gz"
echo "$sha256  $archive" | sha256sum --check --quiet

mkdir -p "$folder"
tar --extract --gzip --file "$archive" --directory "$folder"
echo "instruments of $release are in $folder"
