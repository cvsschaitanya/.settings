#!/bin/sh
# Unread Claude notification marks. A window holds the mark in its @cc_alert
# option until it is in view; a workspace shows one while any of its windows
# holds it, which workspace.sh render works out from the windows themselves.
#   cc-alert.sh mark <pane>      mark the window containing <pane>
#   cc-alert.sh seen <window>    clear <window>'s mark, if it has one
set -u

case "${1:-}" in
mark)
	tmux set -w -t "$2" @cc_alert 1 || exit 0
	;;
seen)
	[ "$(tmux show -wqv -t "$2" @cc_alert)" = 1 ] || exit 0
	tmux set -wu -t "$2" @cc_alert
	;;
*)
	echo "usage: cc-alert.sh mark <pane> | seen <window>" >&2
	exit 1
	;;
esac
tmux refresh-client -S 2>/dev/null
~/.tmux/scripts/workspace.sh render
