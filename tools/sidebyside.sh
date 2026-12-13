#!/usr/bin/env bash
# Usage: tools/sidebyside.sh <a.png> <b.png> <out>
#   Puts a and b next to each other (top-aligned), each with its file name as a label above.
#   Example: tools/sidebyside.sh refs/pal8b.png /tmp/snap.png /tmp/cmp.png
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need magick
[ $# -eq 3 ] || { sed -n '2,5p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 1; }
[ -f "$1" ] && [ -f "$2" ] || die "input not found"
mkdir -p "$(dirname "$3")"
lab() { magick "$1" -background '#444444' -fill white -gravity northwest -splice 0x28 \
    -pointsize 18 -annotate +6+4 "$(basename "$1")" miff:-; }
{ lab "$1" > "${3}.a.miff"; lab "$2" > "${3}.b.miff"; }
magick "${3}.a.miff" "${3}.b.miff" -background '#444444' -gravity north -splice 6x0 +append "$3"
rm -f "${3}.a.miff" "${3}.b.miff"
echo "$3"
