#!/usr/bin/env bash
# Usage: tools/lint.sh [--fix] [--tree DIR] [files...]
#   Default files: every *.qml under the tree (default: this repo) except mockups/, .claude/,
#   tools/fixtures/. Checks (1) qmlformat output == file, (2) qmllint (Qt 6.12).
#   --fix rewrites files with qmlformat first. Output is `file:line: message`.
#   Exit 1 on format diffs or real lint problems (import, type, unqualified, missing-property,
#   syntax, ...). Set LINT_ALL=1 to also print non-failing categories (prefixed "note").
# `import qs.*` resolves through a generated mirror of the tree (see tools/README.md).
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
need jq

fix=0; tree="$REPO_ROOT"; files=()
while [ $# -gt 0 ]; do
    case "$1" in
        --fix) fix=1 ;;
        --tree) tree="$(cd "$2" && pwd)"; shift ;;
        -h|--help) sed -n '2,9p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
        -*) die "unknown option $1" ;;
        *) files+=("$(realpath "$1")") ;;
    esac
    shift
done
cd "$tree"
if [ ${#files[@]} -eq 0 ]; then
    mapfile -t files < <(find . -name '*.qml' \
        -not -path './mockups/*' -not -path './.claude/*' -not -path './tools/fixtures/*' \
        -not -path './.git/*' | sort | sed "s|^\.|$tree|")
fi
[ ${#files[@]} -gt 0 ] || { echo "no qml files"; exit 0; }

# Categories that fail the run.
FAIL_IDS='import|unresolved-type|missing-type|unqualified|missing-property|syntax|unresolved-alias|incompatible-type|read-only-property|required|signal-handler-parameters|property-override|duplicated-name|inheritance-cycle|alias-cycle|missing-enum-entry|duplicate-property-binding|compiler|unresolved-type|top-level-component'

# Mirror: <mirror>/qs/<dir>/Foo.qml (copies, not symlinks: qmllint follows links to the real dir and misses the qmldir) + qmldir per dir, so `import qs.dir` works.
mirror="$(mktemp -d "$RUNDIR/qs-lint.XXXXXX")"
trap 'rm -rf "$mirror"' EXIT
while IFS= read -r f; do
    rel="${f#"$tree"/}"; d="$(dirname "$rel")"; b="$(basename "$rel")"
    [ "$d" = "." ] && md="$mirror/qs" || md="$mirror/qs/$d"
    mkdir -p "$md"; cp "$f" "$md/$b"
    mod="qs"; [ "$d" = "." ] || mod="qs.${d//\//.}"
    [ -f "$md/qmldir" ] || echo "module $mod" > "$md/qmldir"
    case "$b" in [A-Z]*.qml)
        t="${b%.qml}"
        if grep -qE '^\s*pragma\s+Singleton' "$f"; then echo "singleton $t 1.0 $b" >> "$md/qmldir"
        else echo "$t 1.0 $b" >> "$md/qmldir"; fi ;;
    esac
done < <(find . -name '*.qml' -not -path './mockups/*' -not -path './.claude/*' \
    -not -path './tools/*' -not -path './.git/*' | sed "s|^\.|$tree|")

rc=0
show() { echo "${1#"$tree"/}"; }

# 1. format
for f in "${files[@]}"; do
    if [ $fix -eq 1 ]; then
        "$QT6BIN/qmlformat" -i "$f" || { echo "$(show "$f"):1: qmlformat failed"; rc=1; }
        continue
    fi
    out="$("$QT6BIN/qmlformat" "$f" 2>&1)" || { echo "$(show "$f"):1: qmlformat failed: $out" | head -3; rc=1; continue; }
    if ! diff -q <(printf '%s\n' "$out") "$f" >/dev/null; then
        ln="$(diff <(printf '%s\n' "$out") "$f" | sed -n '/^[0-9]/{s/[^0-9].*//;p;q}' || true)"
        echo "$(show "$f"):$ln: format differs (run tools/lint.sh --fix)"; rc=1
    fi
done

# 1b. property names like `onAccent` are parsed as signal handlers and fail at
# load time, but qmllint does not flag them.
for f in "${files[@]}"; do
    while IFS=: read -r ln _; do
        echo "$(show "$f"):$ln: property name starts with 'on' + capital (parsed as a signal handler); rename it [on-property]"; rc=1
    done < <(grep -nE '^\s*((readonly|required|default)\s+)*property\s+\S+\s+on[A-Z]' "$f" || true)
done

# 2. lint (the mirror paths, so singletons and sibling types resolve like in Quickshell)
lintfiles=()
for f in "${files[@]}"; do
    m="$mirror/qs/${f#"$tree"/}"
    if [ -e "$m" ]; then lintfiles+=("$m"); else lintfiles+=("$f"); fi
done
json="$("$QT6BIN/qmllint" -I /usr/lib/qt6/qml -I "$mirror" --json - "${lintfiles[@]}" 2>/dev/null || true)"
[ -n "$json" ] || die "qmllint produced no output"
lines="$(jq -r --arg ids "^($FAIL_IDS)\$" --arg all "${LINT_ALL:-0}" --arg pre "$mirror/qs/" '
    .files[] | .filename as $fn | .warnings[]
    | select(.id != "uncreatable-type")
    | (.id | test($ids)) as $fail
    | select($fail or $all == "1")
    | "\($fail)\t\($fn | ltrimstr($pre))\t\(.line // 1)\t\(.message | split("\n")[0]) [\(.id)]"' <<<"$json")"
if [ -n "$lines" ]; then
    while IFS=$'\t' read -r failing fn ln msg; do
        # qmllint cannot resolve Quickshell value-type groups (margins.top, anchor.item, ...). Skip.
        src="$(sed -n "${ln}p" "$tree/$fn" 2>/dev/null || true)"
        if [[ "$src" =~ ^[[:space:]]*(anchor|margins)[.{[:space:]] ]]; then continue; fi
        if [ "$failing" = true ]; then echo "$fn:$ln: $msg"; rc=1; else echo "note $fn:$ln: $msg"; fi
    done <<<"$lines"
fi
[ $rc -eq 0 ] && echo "lint ok (${#files[@]} files)"
exit $rc
