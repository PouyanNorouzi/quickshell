#!/usr/bin/env bash
# Usage: tools/keys.sh <wtype args...>
#   Thin wrapper around wtype (types into the FOCUSED window, so only use while the shell under test
#   has keyboard focus). Examples:  tools/keys.sh -k Escape    tools/keys.sh -M ctrl -k k -m ctrl
#   Needs wtype (sudo pacman -S wtype). Prints a hint and exits 127 if it is missing.
#   Refuses to run unless QS_ALLOW_INPUT=1 (the user approved keyboard tests).
set -euo pipefail
# Moves the user's real cursor / types into their session: only with the
# user's go-ahead for this test session (AGENTS.md, Safety).
if [ "${QS_ALLOW_INPUT:-}" != 1 ]; then
    echo "refused: keys.sh affects the user's live session. Ask the user first, then run it with QS_ALLOW_INPUT=1." >&2
    exit 3
fi
if ! command -v wtype >/dev/null 2>&1; then
    echo "error: wtype is not installed. Install it with: sudo pacman -S wtype" >&2
    exit 127
fi
[ $# -gt 0 ] || { sed -n '2,5p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 1; }
exec wtype "$@"
