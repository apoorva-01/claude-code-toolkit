#!/usr/bin/env bash
# stop-summary.sh — at session Stop, print a 3-line digest of repo changes.
# Stop hook. Output goes to user. Never fails (set -u off).

set -o pipefail

# Find the working dir from the hook payload, fall back to PWD.
input="$(cat 2>/dev/null || true)"
cwd="$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)"
[ -z "$cwd" ] && cwd="$PWD"

cd "$cwd" 2>/dev/null || exit 0

# Only run inside a git repo.
git rev-parse --git-dir >/dev/null 2>&1 || exit 0

# If nothing changed, stay silent.
if [ -z "$(git status --porcelain 2>/dev/null)" ]; then
  exit 0
fi

stat="$(git diff --shortstat HEAD 2>/dev/null)"
files_changed="$(git diff --name-only HEAD 2>/dev/null | wc -l | tr -d ' ')"
new_files="$(git ls-files --others --exclude-standard 2>/dev/null | wc -l | tr -d ' ')"

printf '── session digest ─────────────────────────────\n'
[ -n "$stat" ] && printf '  changes: %s\n' "$stat"
printf '  modified: %s file(s) | new: %s file(s)\n' "$files_changed" "$new_files"

# code-map drift line — only if a graphify code-map exists in the repo.
map="graphify-out/graph.code-map.json"
if [ -f "$map" ]; then
  map_age=$(( ( $(date +%s) - $(stat -f %m "$map" 2>/dev/null || stat -c %Y "$map" 2>/dev/null || echo 0) ) / 86400 ))
  affected=$(git diff --name-only HEAD 2>/dev/null | jq -R -s --slurpfile m <(jq -c '[.nodes[]? | .file // empty] // []' "$map" 2>/dev/null) '
    split("\n") | map(select(length>0)) as $changed |
    ($m[0] // []) as $mapped |
    [$changed[] | select(. as $c | $mapped | index($c))] | length
  ' 2>/dev/null || echo 0)
  if [ "${affected:-0}" != "0" ] && [ "${affected:-0}" != "" ]; then
    printf '  code-map drift: %s node-file(s) affected — run /graphify . --code-map --update\n' "$affected"
  elif [ "$map_age" -gt 7 ]; then
    printf '  code-map: %sd old — consider /graphify . --code-map --update\n' "$map_age"
  fi
fi

printf '───────────────────────────────────────────────\n'
exit 0
