#!/usr/bin/env bash
# __#__~/.tmux/scripts/claude-session-id-for-pane.sh__#__
# Usage: claude-session-id-for-pane.sh <pane_id>
# Prints the id of the live Claude Code session in the given tmux pane.
# Exits 1 with no output when the pane runs no live session.
#
# Each live Claude Code process writes ~/.claude/sessions/<pid>.json with a
# "tmux" field ending in ".<pane_id>", so the pane id alone identifies the session.
set -euo pipefail

pane_id="$1"
sessions_dir="$HOME/.claude/sessions"

# Newest matching file wins; a dead pid is skipped so stale files cannot match.
session_id=$(
  jq -r --arg pane ".$pane_id" '
    select((.tmux // "") | endswith($pane))
    | "\(.updatedAt // 0)\t\(.pid)\t\(.sessionId)"
  ' "$sessions_dir"/*.json 2>/dev/null |
    sort -rn |
    while IFS=$'\t' read -r _ pid sid; do
      if kill -0 "$pid" 2>/dev/null; then
        echo "$sid"
        break
      fi
    done
)

[ -n "$session_id" ] || exit 1
echo "$session_id"
