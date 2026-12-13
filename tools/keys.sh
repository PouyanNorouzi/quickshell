#!/usr/bin/env bash
# Usage: tools/keys.sh <wtype args...>
#   Thin wrapper around wtype (types into the FOCUSED window, so only use while the shell under test
#   has keyboard focus). Examples:  tools/keys.sh -k Escape    tools/keys.sh -M ctrl -k k -m ctrl
#   Needs wtype (sudo pacman -S wtype). Prints a hint and exits 127 if it is missing.
set -euo pipefail
if ! command -v wtype >/dev/null 2>&1; then
    echo "error: wtype is not installed. Install it with: sudo pacman -S wtype" >&2
    exit 127
fi
[ $# -gt 0 ] || { sed -n '2,5p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 1; }
exec wtype "$@"
