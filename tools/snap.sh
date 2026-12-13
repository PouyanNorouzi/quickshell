#!/usr/bin/env bash
# Usage: tools/snap.sh --tree <dir> --out <png> [--headless main|compact] [--real DP-1|HDMI-A-1]
#          [--ipc "target fn [args]"]... [--cmd "shell command"]... [--wait ms] [--crop WxH+X+Y]
#   Under the shared screen lock: start qs -p <tree>, wait until loaded, run each --ipc / --cmd in
#   order (sleep --wait ms, default 500, after loading and after each step), grim the monitor, crop,
#   then kill the instance and remove the headless monitors it created.
#   Default: --headless main. --cmd runs with env QS_PID set. Prints the output path; exits 2 if
#   QML warnings were logged (the image is still written), 1 on hard failure.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need qs; need hyprctl; need grim; need magick

usage() { sed -n '2,9p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit "${1:-1}"; }

tree=""; out=""; mode=main; real=""; wait_ms=500; crop=""; actions=()
while [ $# -gt 0 ]; do
    case "$1" in
        --tree) tree="${2:?}"; shift ;;
        --out) out="${2:?}"; shift ;;
        --headless) mode="${2:?}"; shift ;;
        --real) real="${2:?}"; shift ;;
        --ipc) actions+=("ipc:${2:?}"); shift ;;
        --cmd) actions+=("cmd:${2:?}"); shift ;;
        --wait) wait_ms="${2:?}"; shift ;;
        --crop) crop="${2:?}"; shift ;;
        -h|--help) usage 0 ;;
        *) usage ;;
    esac
    shift
done
[ -n "$tree" ] && [ -n "$out" ] || usage
tree="$(realpath "$tree")"; [ -e "$tree" ] || die "no such tree: $tree"
mkdir -p "$(dirname "$out")"; out="$(realpath -m "$out")"
case "$mode" in main|compact) ;; *) usage ;; esac

cleanup() { stop_qs; remove_created_monitors; }
trap cleanup EXIT

nap() { sleep "$(awk "BEGIN{print $1/1000}")"; }

take_screen_lock
if [ -n "$real" ]; then
    unset QS_SCREENS QS_SCREEN_ROLES
    export QS_SCREENS="$real"; mon="$real"
else
    headless_env "$mode"
    [ "$mode" = main ] && mon=QS-TEST-MAIN || mon=QS-TEST-COMPACT
    export QS_SCREENS="$mon"
    [ "$mode" = main ] && export QS_SCREEN_ROLES="QS-TEST-MAIN=DP-1" || export QS_SCREEN_ROLES="QS-TEST-COMPACT=HDMI-A-1"
fi

log="$(mktemp "$RUNDIR/qs-snap.XXXXXX.log")"
start_qs "$tree" "$log"
wait_loaded || { echo "qs failed to load:"; filter_log < "$log"; rm -f "$log"; die "config did not load"; }
export QS_PID
nap "$wait_ms"

for a in "${actions[@]}"; do
    case "$a" in
        ipc:*)
            read -r -a argv <<<"${a#ipc:}"
            i=0
            until qs ipc --pid "$QS_PID" call "${argv[@]}" >/dev/null 2>"$log.ipcerr"; do
                i=$((i+1)); [ $i -lt 20 ] || { cat "$log.ipcerr" >&2; die "ipc failed: ${a#ipc:}"; }
                sleep 0.25
            done ;;
        cmd:*) bash -c "${a#cmd:}" ;;
    esac
    nap "$wait_ms"
done

grim -o "$mon" "$out" || die "grim failed for $mon"
[ -z "$crop" ] || magick "$out" -crop "$crop" +repage "$out"
echo "$out"
bad="$(filter_log < "$log")"
rm -f "$log" "$log.ipcerr"
if [ -n "$bad" ]; then echo "$bad"; exit 2; fi
