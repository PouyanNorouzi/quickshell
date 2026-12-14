#!/usr/bin/env bash
# Run a whole multi-step test session under the shared screen lock, e.g.
#   tools/locked.sh bash /path/to/session.sh
# Inside, run.sh / snap.sh don't take the lock again (QS_DEV_LOCK_HELD=1), so
# a `run.sh --keep` instance, its headless monitors and your ipc calls can't be
# disturbed by another agent's test. Clean up (kill PID, headless.sh down)
# inside the session.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
if [ $# -eq 0 ] || [ "$1" = -h ]; then
    sed -n 2,7p "$0" | sed 's/^# \{0,1\}//'
    exit 0
fi
take_screen_lock
QS_DEV_LOCK_HELD=1 "$@"
