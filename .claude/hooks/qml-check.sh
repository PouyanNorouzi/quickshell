#!/usr/bin/env bash
# PostToolUse hook: format + lint a .qml file Claude just wrote or edited.
# Exit 2 with messages on stderr feeds problems back to the agent.
set -uo pipefail
f=$(jq -r '.tool_input.file_path // .tool_response.filePath // empty')
[[ -n "$f" && "$f" == *.qml && -f "$f" ]] || exit 0
case "$f" in */mockups/*|*/tools/fixtures/*) exit 0 ;; esac
root=$(git -C "$(dirname "$f")" rev-parse --show-toplevel 2>/dev/null) || exit 0
[[ -x "$root/tools/lint.sh" ]] || exit 0
out=$("$root/tools/lint.sh" --fix --tree "$root" "$f" 2>&1) && exit 0
echo "QML check failed for $f (file was auto-formatted):" >&2
echo "$out" | head -40 >&2
exit 2
