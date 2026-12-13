#!/usr/bin/env bash
# Usage: tools/zoom.sh <png> <WxH+X+Y> [scale=8] <out>
#   Crop a region and magnify it with nearest-neighbour (see individual pixels, fillets, AA).
#   Example: tools/zoom.sh shot.png 40x40+0+30 10 /tmp/fillet.png
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need magick
case $# in
    3) png="$1"; geom="$2"; scale=8; out="$3" ;;
    4) png="$1"; geom="$2"; scale="$3"; out="$4" ;;
    *) sed -n '2,5p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
[ -f "$png" ] || die "no such file: $png"
mkdir -p "$(dirname "$out")"
magick "$png" -crop "$geom" +repage -filter point -resize "$((scale * 100))%" "$out"
echo "$out"
