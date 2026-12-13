#!/usr/bin/env bash
# Usage: tools/run.sh <tree> [--headless main|compact|both] [--real] [--seconds N] [--keep]
#   Starts `qs -p <tree>` (a dir with shell.qml, or a .qml file), waits N s (default 3), prints
#   only WARN/ERROR/ReferenceError/TypeError/binding-loop log lines, exits 1 if any (or if qs died).
#   Default: headless main (QS-TEST-MAIN 2560x1440 acting as DP-1). QS_SCREENS/QS_SCREEN_ROLES are set.
#   --real     real monitors, QS_SCREENS unset (end-of-wave checks only; windows appear on screen)
#   --keep     leave qs and the headless monitors running; prints PID=<pid> and LOG=<file>.
#              Later: `qs ipc --pid <pid> call ...`, `kill <pid>`, `tools/headless.sh down`.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need qs; need hyprctl

usage() { sed -n '2,9p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit "${1:-1}"; }

tree=""; mode=main; real=0; secs=3; keep=0
while [ $# -gt 0 ]; do
    case "$1" in
        --headless) mode="${2:?}"; shift ;;
        --real) real=1 ;;
        --seconds) secs="${2:?}"; shift ;;
        --keep) keep=1 ;;
        -h|--help) usage 0 ;;
        -*) usage ;;
        *) tree="$1" ;;
    esac
    shift
done
[ -n "$tree" ] || usage
tree="$(realpath "$tree")"
[ -e "$tree" ] || die "no such tree: $tree"
case "$mode" in main|compact|both) ;; *) usage ;; esac

cleanup() {
    if [ $keep -eq 0 ]; then stop_qs; remove_created_monitors; fi
}
trap cleanup EXIT

take_screen_lock
if [ $real -eq 0 ]; then headless_env "$mode"; else unset QS_SCREENS QS_SCREEN_ROLES; fi

log="$(mktemp "$RUNDIR/qs-run.XXXXXX.log")"
start_qs "$tree" "$log"
loaded=1; wait_loaded || loaded=0
# Keep watching for the remaining time (stop early if qs died).
end=$((SECONDS + secs))
while [ $SECONDS -lt $end ] && kill -0 "$QS_PID" 2>/dev/null; do sleep 0.2; done

rc=0
if ! kill -0 "$QS_PID" 2>/dev/null; then echo "qs exited early (log: $log)"; rc=1; fi
[ $loaded -eq 1 ] || { echo "no 'Configuration Loaded' seen"; rc=1; }
bad="$(filter_log < "$log")"
if [ -n "$bad" ]; then echo "$bad"; rc=1; fi
[ $rc -eq 0 ] && echo "run ok (${secs}s)"
if [ $keep -eq 1 ]; then
    echo "PID=$QS_PID"; echo "LOG=$log"
    [ ${#CREATED_MONITORS[@]} -eq 0 ] || echo "created monitors: ${CREATED_MONITORS[*]} (remove: tools/headless.sh down)"
else
    rm -f "$log"
fi
exit $rc
