#!/usr/bin/env bash
# pre-bash-safety.sh — block obvious destructive commands.
# PreToolUse hook for Bash. Reads the tool call as JSON on stdin.
# Exits 2 with a one-line reason → harness blocks the command. Exits 0 to allow.

set -euo pipefail

input="$(cat)"
cmd="$(printf '%s' "$input" | jq -r '.tool_input.command // empty')"

[ -z "$cmd" ] && exit 0

block() {
  printf 'pre-bash-safety: refusing to run — %s.\n' "$1" >&2
  printf '  command: %s\n' "$cmd" >&2
  exit 2
}

# Normalize for matching (collapse whitespace).
norm="$(printf '%s' "$cmd" | tr -s '[:space:]' ' ')"

# Catastrophic filesystem deletes.
case "$norm" in
  *"rm -rf /"*|*"rm -rf /*"*|*"rm -rf --no-preserve-root"*) block "filesystem-wide rm -rf" ;;
  *"rm -rf ~"*|*"rm -rf ~/"*|*"rm -rf \$HOME"*) block "deleting home directory" ;;
esac

# Fork bomb.
case "$norm" in
  *":(){"*":|:&"*"};:"*) block "fork bomb" ;;
esac

# Force-push to protected branches.
if printf '%s' "$norm" | grep -Eq 'git[[:space:]]+push[[:space:]]+(.*[[:space:]])?(--force|-f)([[:space:]]|$)'; then
  if printf '%s' "$norm" | grep -Eq '(origin|upstream)[[:space:]]+(main|master|prod|production|release)([:[:space:]]|$)'; then
    block "force-push to a protected branch"
  fi
fi

# Hard reset that drops local work.
case "$norm" in
  *"git reset --hard"*|*"git checkout ."*|*"git restore ."*|*"git clean -fd"*|*"git clean -fdx"*)
    if [ "${CLAUDE_ALLOW_DESTRUCTIVE_GIT:-0}" != "1" ]; then
      block "destructive git op (set CLAUDE_ALLOW_DESTRUCTIVE_GIT=1 to allow)"
    fi
    ;;
esac

# Bypassing hooks / signing.
case "$norm" in
  *"--no-verify"*) block "--no-verify bypasses git hooks" ;;
esac

exit 0
