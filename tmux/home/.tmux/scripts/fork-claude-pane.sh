#!/usr/bin/env bash
# __#__~/.tmux/scripts/fork-claude-pane.sh__#__
# Usage: fork-claude-pane.sh <pane_id> <pane_current_path> [prompt]
# Splits a pane by its shape (see split-direction.sh) and starts a fork of
# pane_id's Claude Code or Cursor CLI session in the new pane. The fork gets
# a new session id; the original pane is untouched.
# An optional prompt becomes the fork's first message.
# SIDE_CHANGE_SPLIT_PANE, if set, is the pane that is split; the session still
# comes from pane_id.
#
# The command is typed into the new pane's interactive shell, so the user's
# `claude` shell function (and its restart wrapper) is in scope.
set -euo pipefail

pane_id="$1"
cwd="$2"
prompt="${3:-}"
scripts="$(dirname "$0")"
split_pane="${SIDE_CHANGE_SPLIT_PANE:-$pane_id}"

# Cursor CLI has no fork flag. A chat is a directory whose store.db holds
# content-addressed blobs plus a meta row naming the chat's own id, so a copy
# with that id rewritten is an independent chat with the same history.
fork_cursor_chat() {
  local src="$1" new_id dst meta
  new_id=$(uuidgen | tr '[:upper:]' '[:lower:]')
  dst="$(dirname "$src")/$new_id"
  mkdir "$dst"
  sqlite3 "$src/store.db" ".backup '$dst/store.db'"
  meta=$(sqlite3 "$dst/store.db" "select value from meta where key = '0'" |
    xxd -r -p |
    jq -c --arg id "$new_id" '.agentId = $id | .name = ((.name // "Chat") + " (fork)")' |
    xxd -p | tr -d '\n')
  sqlite3 "$dst/store.db" "update meta set value = '$meta' where key = '0'"
  if [ -f "$src/meta.json" ]; then
    jq -c '.title = ((.title // "Chat") + " (fork)")' "$src/meta.json" > "$dst/meta.json"
  fi
  if [ -f "$src/prompt_history.json" ]; then
    cp "$src/prompt_history.json" "$dst/"
  fi
  echo "$new_id"
}

if session_id=$("$scripts/claude-session-id-for-pane.sh" "$pane_id"); then
  cmd="claude --resume $session_id --fork-session"
elif chat_dir=$("$scripts/cursor-chat-dir-for-pane.sh" "$pane_id"); then
  cmd="cursor-agent --resume $(fork_cursor_chat "$chat_dir")"
else
  tmux display-message "No Claude Code or Cursor CLI session found in pane $pane_id"
  exit 1
fi

# A typed tty line holds at most 1024 bytes on macOS (MAX_CANON), so a long
# prompt goes through a file and the typed command stays short.
if [ -n "$prompt" ]; then
  prompt_file=$(mktemp "${TMPDIR:-/tmp}/fork-prompt.XXXXXX")
  printf '%s' "$prompt" > "$prompt_file"
  cmd="$cmd \"\$(cat $(printf '%q' "$prompt_file"))\""
fi

split_flag=$("$scripts/split-direction.sh" "$split_pane")
new_pane=$(tmux split-window "$split_flag" -t "$split_pane" -c "$cwd" -P -F '#{pane_id}')
tmux send-keys -t "$new_pane" "$cmd" Enter

# tmux run-shell (the prefix+B binding) shows stdout in the pane, so only the
# prompted path, which a script calls, prints the new pane id.
if [ -n "$prompt" ]; then echo "$new_pane"; fi
