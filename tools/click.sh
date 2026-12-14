#!/usr/bin/env bash
# Synthetic mouse input for tests: move the cursor to global layout
# coordinates (as in `hyprctl monitors`) and click or scroll there.
# Uses Hyprland's cursor move + wlrctl's virtual pointer (no root needed).
# The cursor is put back where it was afterwards unless --stay is given.
#
#   tools/click.sh <x> <y> [left|right|middle]     click (default left)
#   tools/click.sh <x> <y> scroll <notches>        scroll whole wheel notches (positive = down)
#   tools/click.sh <x> <y> move                    only move
#   add --stay as the last argument to leave the cursor there
# Refuses to run unless QS_ALLOW_INPUT=1 (the user approved mouse tests).
set -euo pipefail
# Moves the user's real cursor / types into their session: only with the
# user's go-ahead for this test session (AGENTS.md, Safety).
if [ "${QS_ALLOW_INPUT:-}" != 1 ]; then
    echo "refused: click.sh affects the user's live session. Ask the user first, then run it with QS_ALLOW_INPUT=1." >&2
    exit 3
fi

usage() { sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
[ $# -ge 2 ] || usage
command -v wlrctl >/dev/null || { echo "wlrctl missing: yay -S wlrctl" >&2; exit 127; }

stay=0
args=("$@")
if [ "${args[-1]}" = "--stay" ]; then stay=1; unset 'args[-1]'; fi
x="${args[0]}"; y="${args[1]}"; action="${args[2]:-left}"

old="$(hyprctl cursorpos | tr -d ' ')"
moveto() { hyprctl dispatch "hl.dsp.cursor.move({ x = $1, y = $2 })" >/dev/null; }

# One wheel notch: wlrctl's scroll value is in pointer-axis units; about 15
# of them make one 120-unit angleDelta notch in Qt (measured in wave 3).
NOTCH=15
moveto "$x" "$y"
# Give the compositor time to apply the move before the button event, and
# the client time to handle the event before the cursor is moved back
# (wave 3: 50 ms sometimes clicked at the old spot or lost the scroll).
sleep 0.15
case "$action" in
    left|right|middle) wlrctl pointer click "$action" ;;
    scroll) wlrctl pointer scroll $(( ${args[3]:-1} * NOTCH )) 0 ;;
    move) ;;
    *) usage ;;
esac
sleep 0.3
if [ $stay -eq 0 ]; then moveto "${old%,*}" "${old#*,}"; fi
echo "$action at $x,$y"
