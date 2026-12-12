#!/usr/bin/env bash
# __#__~/.tmux/scripts/split-direction.sh__#__
# Usage: split-direction.sh <pane_id>
# Prints the split-window flag for the pane's on-screen shape: -h (side by
# side) for a pane at least as wide as it is tall, else -v (top and bottom).
# Cells are scaled by the client cell size, or by 2:1 when tmux reports none.
set -euo pipefail

tmux display-message -t "$1" -p \
  '#{pane_width} #{pane_height} #{client_cell_width} #{client_cell_height}' |
  awk '{ ratio = ($3 > 0 && $4 > 0) ? $4 / $3 : 2
         print ($1 >= $2 * ratio) ? "-h" : "-v" }'
