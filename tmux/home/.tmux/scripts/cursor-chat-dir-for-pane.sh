#!/usr/bin/env bash
# __#__~/.tmux/scripts/cursor-chat-dir-for-pane.sh__#__
# Usage: cursor-chat-dir-for-pane.sh <pane_id>
# Prints the chat directory (~/.cursor/chats/<workspace-hash>/<chatId>) of the
# live Cursor CLI session in the given tmux pane.
# Exits 1 with no output when the pane runs no live session.
#
# A running Cursor CLI process holds its chat's store.db open, so the chat is
# read from the open files of the pane's process tree.
set -euo pipefail

pane_id="$1"
pane_pid=$(tmux display-message -p -t "$pane_id" '#{pane_pid}')

pids=$(
  ps -Ao pid=,ppid= | awk -v root="$pane_pid" '
    { parent[$1] = $2 }
    END {
      for (pid in parent) {
        for (p = pid; p != "" && p != 0 && p != 1; p = parent[p]) {
          if (p == root) { print pid; break }
        }
      }
    }' | paste -sd, -
)
[ -n "$pids" ] || exit 1

store=$(
  lsof -a -p "$pids" -Fn 2>/dev/null |
    sed -n 's|^n\(.*/\.cursor/chats/[^/]*/[^/]*\)/store\.db$|\1|p' |
    head -1 || true
)

[ -n "$store" ] || exit 1
echo "$store"
