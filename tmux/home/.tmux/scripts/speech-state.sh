#!/bin/sh
# Record the speech state for the status-right marker: "play", "paused", or
# no argument for idle. Redraws every client's status bar at once, since
# status-interval would otherwise delay the marker by seconds.
tmux set -g @speech "${1:-}"
tmux list-clients -F '#{client_name}' | while read -r client; do
  tmux refresh-client -S -t "$client"
done
