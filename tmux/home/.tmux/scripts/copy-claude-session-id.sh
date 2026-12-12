#!/usr/bin/env bash
# __#__~/.tmux/scripts/copy-claude-session-id.sh__#__
# Usage: copy-claude-session-id.sh <pane_id>
# Copies the Claude Code session id or Cursor CLI chat id running in the given
# tmux pane to the clipboard (no trailing newline) and shows it in the tmux
# status line.
set -euo pipefail

pane_id="$1"
scripts="$(dirname "$0")"

if session_id=$("$scripts/claude-session-id-for-pane.sh" "$pane_id"); then
  :
elif chat_dir=$("$scripts/cursor-chat-dir-for-pane.sh" "$pane_id"); then
  session_id=$(basename "$chat_dir")
else
  tmux display-message "No Claude Code or Cursor CLI session found in pane $pane_id"
  exit 1
fi

printf %s "$session_id" | pbcopy
tmux display-message -d 1500 "Copied session id: $session_id"
