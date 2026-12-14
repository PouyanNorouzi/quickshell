#!/usr/bin/env bash
# Synthetic mouse input for tests: move the cursor to global layout
# coordinates (as in `hyprctl monitors`) and click or scroll there.
# Uses Hyprland's cursor move + wlrctl's virtual pointer (no root needed).
# The cursor is put back where it was afterwards unless --stay is given.
#
#   tools/click.sh <x> <y> [left|right|middle]     click (default left)
#   tools/click.sh <x> <y> scroll <dy>             scroll (positive = down)
#   tools/click.sh <x> <y> move                    only move
#   add --stay as the last argument to leave the cursor there
set -euo pipefail

usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
[ $# -ge 2 ] || usage
command -v wlrctl >/dev/null || { echo "wlrctl missing: yay -S wlrctl" >&2; exit 127; }

stay=0
args=("$@")
if [ "${args[-1]}" = "--stay" ]; then stay=1; unset 'args[-1]'; fi
x="${args[0]}"; y="${args[1]}"; action="${args[2]:-left}"

old="$(hyprctl cursorpos | tr -d ' ')"
moveto() { hyprctl dispatch "hl.dsp.cursor.move({ x = $1, y = $2 })" >/dev/null; }

moveto "$x" "$y"
sleep 0.05
case "$action" in
    left|right|middle) wlrctl pointer click "$action" ;;
    scroll) wlrctl pointer scroll "${args[3]:-1}" 0 ;;
    move) ;;
    *) usage ;;
esac
sleep 0.05
if [ $stay -eq 0 ]; then moveto "${old%,*}" "${old#*,}"; fi
echo "$action at $x,$y"
