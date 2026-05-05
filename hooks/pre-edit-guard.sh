#!/usr/bin/env bash
# pre-edit-guard.sh — block Edit/Write to sensitive files unless CLAUDE_ALLOW_LOCKFILE_EDIT=1.
# PreToolUse hook for Edit|Write|MultiEdit. Reads the tool call as JSON on stdin.
# Exits 2 with a one-line reason → harness blocks the call. Exits 0 to allow.

set -euo pipefail

input="$(cat)"
path="$(printf '%s' "$input" | jq -r '.tool_input.file_path // .tool_input.path // empty')"

[ -z "$path" ] && exit 0

base="$(basename -- "$path")"

block() {
  printf 'pre-edit-guard: refusing to edit %s (%s). Set CLAUDE_ALLOW_LOCKFILE_EDIT=1 to override.\n' "$path" "$1" >&2
  exit 2
}

case "$base" in
  .env|.env.*|*.env) block "secret env file" ;;
  *.pem|*.key|id_rsa|id_rsa.*|id_ed25519|id_ed25519.*) block "private key / cert" ;;
  .npmrc|.pypirc|.netrc) block "credential file" ;;
esac

if [ "${CLAUDE_ALLOW_LOCKFILE_EDIT:-0}" != "1" ]; then
  case "$base" in
    package-lock.json|pnpm-lock.yaml|yarn.lock|Cargo.lock|poetry.lock|Pipfile.lock|Gemfile.lock|composer.lock|go.sum)
      block "lockfile (regenerate via package manager)"
      ;;
  esac
fi

exit 0
