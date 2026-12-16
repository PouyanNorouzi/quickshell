# Shared helpers. Source this file; do not run it.
# shellcheck shell=bash

TOOLS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$TOOLS_DIR/.." && pwd)"
QT6BIN=/usr/lib/qt6/bin   # NOTE: /usr/bin/qmllint and qmlformat are Qt5! Always use these.
RUNDIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
LOCKFILE="$RUNDIR/qs-dev-screen.lock"

die() { echo "error: $*" >&2; exit 1; }

need() { command -v "$1" >/dev/null 2>&1 || die "missing command: $1"; }

# Take the shared screen lock (fd 9). Parallel agents queue here.
# QS_DEV_LOCK_HELD=1: the caller already holds it (a whole test session run
# under `tools/locked.sh`), so don't wait on it again.
take_screen_lock() {
    [ "${QS_DEV_LOCK_HELD:-}" = 1 ] && return 0
    exec 9>"$LOCKFILE"
    flock -w 300 9 || die "could not get screen lock $LOCKFILE within 300s"
}

# Strip ANSI colour codes.
strip_ansi() { sed -E 's/\x1b\[[0-9;]*m//g'; }

# Log lines that matter. Drops known harmless warnings (Qt version, playerctld, notification name taken).
filter_log() {
    strip_ansi | grep -E 'WARN|ERROR|ReferenceError|TypeError|[Bb]inding loop' \
        | grep -v 'built against Qt' \
        | grep -v 'playerctld' \
        | grep -v 'quickshell.service.notifications: \(Could not register\|Registration will be attempted\)' || true   # dunst (or the real shell) owns the name   # playerctld proxy with no player: Quickshell's own D-Bus reads warn
}

# ---- instance / headless helpers (used by run.sh and snap.sh) ----

QS_PID=""
CREATED_MONITORS=()
QS_LOG=""

# headless_env main|compact|both : bring monitors up, export QS_SCREENS / QS_SCREEN_ROLES.
headless_env() {
    local mode="$1" line names=() roles=()
    while read -r line; do
        [ -n "$line" ] && { [ "${line%% *}" = created ] && CREATED_MONITORS+=("${line#* }"); }
    done < <("$TOOLS_DIR/headless.sh" up "$mode")
    case "$mode" in
        main|both) names+=(QS-TEST-MAIN); roles+=(QS-TEST-MAIN=DP-1) ;;
    esac
    case "$mode" in
        compact|both) names+=(QS-TEST-COMPACT); roles+=(QS-TEST-COMPACT=HDMI-A-1) ;;
    esac
    local IFS=,
    export QS_SCREENS="${names[*]}" QS_SCREEN_ROLES="${roles[*]}"
}

# safe_env : test shells must not change the user's live session. Headless
# monitors only move windows; commands still run for real. So by default:
# dev mode with dry-run power actions and app launches, a fake focus-display
# (night light, DDC brightness), fake Bluetooth devices and fake network
# devices (QS_NET_FAKE: no NetworkManager calls). Set
# QS_REAL_SIDE_EFFECTS=1 only with the user's go-ahead for that test.
safe_env() {
    if [ "${QS_REAL_SIDE_EFFECTS:-0}" = 1 ]; then
        echo "warning: QS_REAL_SIDE_EFFECTS=1: power actions, night light, brightness, Bluetooth and network are real" >&2
        return 0
    fi
    [ "${QS_DEBUG:-1}" = 1 ] || die "QS_DEBUG=${QS_DEBUG} would turn off the dry runs; use QS_REAL_SIDE_EFFECTS=1 (user's go-ahead only)"
    export QS_DEBUG=1 QS_SESSION_DRYRUN=1 QS_APPS_DRYRUN=1 QS_BT_FAKE=1 QS_NET_FAKE=1
    export QS_FOCUS_DISPLAY="${QS_FOCUS_DISPLAY:-$TOOLS_DIR/fake-focus-display}"
    case "$QS_FOCUS_DISPLAY" in
        */focus-display | focus-display) die "QS_FOCUS_DISPLAY points at the real focus-display" ;;
    esac
    return 0
}

# start_qs TREE LOGFILE : starts `qs -p TREE` in the background, sets QS_PID.
# Logs (stdout+stderr, no colour) go to LOGFILE. The PID is the real qs PID ($!),
# usable with `qs ipc --pid` / `qs kill --pid`.
start_qs() {
    QS_LOG="$2"
    : > "$QS_LOG"
    safe_env
    # 9>&-: qs must not inherit the screen lock (fd 9), or a `--keep`
    # instance holds it until it exits.
    qs --no-color -p "$1" >"$QS_LOG" 2>&1 9>&- &
    QS_PID=$!
}

# wait_loaded : wait up to 15 s for "Configuration Loaded". Returns 1 if qs died / timed out.
wait_loaded() {
    local i=0
    until grep -q 'Configuration Loaded' "$QS_LOG"; do
        kill -0 "$QS_PID" 2>/dev/null || return 1
        sleep 0.1; i=$((i+1)); [ $i -lt 150 ] || return 1
    done
}

stop_qs() {
    [ -n "$QS_PID" ] || return 0
    if kill -0 "$QS_PID" 2>/dev/null; then
        kill "$QS_PID" 2>/dev/null || true
        local i=0
        while kill -0 "$QS_PID" 2>/dev/null && [ $i -lt 50 ]; do sleep 0.1; i=$((i+1)); done
        kill -9 "$QS_PID" 2>/dev/null || true
    fi
    wait "$QS_PID" 2>/dev/null || true
    QS_PID=""
}

remove_created_monitors() {
    local m
    # Through headless.sh: it undoes the cursor warp Hyprland does on removal.
    [ ${#CREATED_MONITORS[@]} -eq 0 ] || "$TOOLS_DIR/headless.sh" down "${CREATED_MONITORS[@]}" >/dev/null 2>&1 || true
    CREATED_MONITORS=()
}
