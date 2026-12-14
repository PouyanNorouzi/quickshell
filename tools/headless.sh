#!/usr/bin/env bash
# Usage: tools/headless.sh up [main|compact|both] | down [NAME...]
#   up    create headless monitors (idempotent). main = QS-TEST-MAIN 2560x1440 at x=6000,
#         compact = QS-TEST-COMPACT 1920x1080 at x=9000. Default: both.
#         Prints one line per monitor: "created NAME" or "exists NAME".
#   down  remove the named test monitors, default both (ignores missing ones);
#         cursor and focus stay where they were.
# If creation moves focus or the cursor onto the test monitor, they are put back;
# otherwise they are left where the user has them.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need hyprctl; need jq

usage() { sed -n '2,8p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit "${1:-1}"; }

declare -A MODE=([QS-TEST-MAIN]=2560x1440@60 [QS-TEST-COMPACT]=1920x1080@60)
declare -A POS=([QS-TEST-MAIN]=6000x0 [QS-TEST-COMPACT]=9000x0)

exists() { hyprctl monitors -j | jq -e --arg n "$1" 'any(.[]; .name == $n)' >/dev/null; }
focused() { hyprctl monitors -j | jq -r '.[] | select(.focused) | .name'; }
# on_test_monitor "X,Y": true if that global point is inside a QS-TEST-* monitor.
on_test_monitor() {
    local x="${1%,*}" y="${1#*,}"
    hyprctl monitors -j | jq -e --argjson x "${x%.*}" --argjson y "${y%.*}" \
        'any(.[]; (.name | startswith("QS-TEST-")) and $x >= .x and $x < .x + .width
                  and $y >= .y and $y < .y + .height)' >/dev/null
}

create() {
    local n="$1"
    if exists "$n"; then echo "exists $n"; return; fi
    local fm cur
    fm="$(focused)"; cur="$(hyprctl cursorpos | tr -d ' ')"
    hyprctl output create headless "$n" >/dev/null
    local i=0
    until exists "$n"; do sleep 0.1; i=$((i+1)); [ $i -lt 50 ] || die "monitor $n did not appear"; done
    local scale=1
    hyprctl eval "hl.monitor({ output = \"$n\", mode = \"${MODE[$n]}\", position = \"${POS[$n]}\", scale = \"$scale\" })" >/dev/null
    i=0
    until hyprctl monitors -j | jq -e --arg n "$n" --arg w "${MODE[$n]%%x*}" \
        'any(.[]; .name == $n and (.width|tostring) == $w)' >/dev/null; do
        sleep 0.1; i=$((i+1)); [ $i -lt 50 ] || die "monitor $n did not take mode ${MODE[$n]}"
    done
    # Undo only what creation itself did: put focus / cursor back only if they
    # are now on a test monitor. If the user moved the mouse or focus in the
    # meantime, leave it alone (restoring a stale position made it jump back).
    if [[ "$(focused)" == QS-TEST-* ]]; then
        hyprctl dispatch "hl.dsp.focus({ monitor = \"$fm\" })" >/dev/null
    fi
    if on_test_monitor "$(hyprctl cursorpos | tr -d ' ')"; then
        hyprctl dispatch "hl.dsp.cursor.move({ x = ${cur%,*}, y = ${cur#*,} })" >/dev/null 2>&1 || true
    fi
    echo "created $n"
}

cmd="${1:-}"; shift || true
case "$cmd" in
    up)
        which="${1:-both}"
        case "$which" in
            main) create QS-TEST-MAIN ;;
            compact) create QS-TEST-COMPACT ;;
            both) create QS-TEST-MAIN; create QS-TEST-COMPACT ;;
            *) usage ;;
        esac ;;
    down)
        names=("$@"); [ ${#names[@]} -gt 0 ] || names=(QS-TEST-MAIN QS-TEST-COMPACT)
        for n in "${names[@]}"; do
            [[ "$n" == QS-TEST-* ]] || die "not a test monitor: $n"
            exists "$n" || continue
            # Removing a monitor makes Hyprland warp the cursor to the centre
            # of another monitor and focus it, even when the cursor was not on
            # the removed one. Measure right before and after, and undo that.
            fm="$(focused)"; cur="$(hyprctl cursorpos | tr -d ' ')"
            hyprctl output remove "$n" >/dev/null
            i=0
            while exists "$n"; do sleep 0.05; i=$((i+1)); [ $i -lt 60 ] || die "monitor $n was not removed"; done
            if [[ "$fm" != QS-TEST-* ]] && [ "$(focused)" != "$fm" ]; then
                hyprctl dispatch "hl.dsp.focus({ monitor = \"$fm\" })" >/dev/null
            fi
            if ! on_test_monitor "$cur" && [ "$(hyprctl cursorpos | tr -d ' ')" != "$cur" ]; then
                hyprctl dispatch "hl.dsp.cursor.move({ x = ${cur%,*}, y = ${cur#*,} })" >/dev/null 2>&1 || true
            fi
            echo "removed $n"
        done ;;
    -h|--help) usage 0 ;;
    *) usage ;;
esac
