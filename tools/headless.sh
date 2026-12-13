#!/usr/bin/env bash
# Usage: tools/headless.sh up [main|compact|both] | down
#   up    create headless monitors (idempotent). main = QS-TEST-MAIN 2560x1440 at x=6000,
#         compact = QS-TEST-COMPACT 1920x1080 at x=9000. Default: both.
#         Prints one line per monitor: "created NAME" or "exists NAME".
#   down  remove both (ignores missing ones).
# Focus and cursor are restored to where they were if creation moves them.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need hyprctl; need jq

usage() { sed -n '2,8p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit "${1:-1}"; }

declare -A MODE=([QS-TEST-MAIN]=2560x1440@60 [QS-TEST-COMPACT]=1920x1080@60)
declare -A POS=([QS-TEST-MAIN]=6000x0 [QS-TEST-COMPACT]=9000x0)

exists() { hyprctl monitors -j | jq -e --arg n "$1" 'any(.[]; .name == $n)' >/dev/null; }
focused() { hyprctl monitors -j | jq -r '.[] | select(.focused) | .name'; }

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
    # Restore focus / cursor if creation stole them.
    if [ "$(focused)" != "$fm" ]; then
        hyprctl dispatch "hl.dsp.focus({ monitor = \"$fm\" })" >/dev/null
    fi
    hyprctl dispatch "hl.dsp.cursor.move({ x = ${cur%,*}, y = ${cur#*,} })" >/dev/null 2>&1 || true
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
        for n in QS-TEST-MAIN QS-TEST-COMPACT; do
            if exists "$n"; then hyprctl output remove "$n" >/dev/null; echo "removed $n"; fi
        done ;;
    -h|--help) usage 0 ;;
    *) usage ;;
esac
