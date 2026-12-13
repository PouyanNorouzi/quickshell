#!/usr/bin/env bash
# Usage: tools/pixel.sh <png> <x> <y> <#rrggbb> [tolerance=2]
#   Asserts the pixel colour at (x,y); each channel may differ by up to <tolerance> (0-255).
#   Prints "OK|FAIL x,y actual=#.. expected=#..", exit 1 on mismatch.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need magick
[ $# -ge 4 ] || { sed -n '2,5p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 1; }
png="$1"; x="$2"; y="$3"; want="${4#\#}"; tol="${5:-2}"
[ -f "$png" ] || die "no such file: $png"
got="$(magick "$png" -depth 8 -format "%[hex:u.p{$x,$y}]" info: 2>/dev/null)" || die "cannot read pixel $x,$y"
got="${got:0:6}"; want="${want,,}"; got="${got,,}"
ok=1
for i in 0 2 4; do
    a=$((16#${got:$i:2})); b=$((16#${want:$i:2}))
    d=$((a>b ? a-b : b-a)); [ $d -le "$tol" ] || ok=0
done
if [ $ok -eq 1 ]; then echo "OK $x,$y actual=#$got expected=#$want"; else echo "FAIL $x,$y actual=#$got expected=#$want (tol $tol)"; exit 1; fi
