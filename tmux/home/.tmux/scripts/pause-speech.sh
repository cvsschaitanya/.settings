#!/bin/sh
# Toggle pause on the speech started by speak-clipboard.sh: freeze the say
# process, or resume it if it is frozen.
pid=$(pgrep -x say | head -n 1)
[ -n "$pid" ] || exit 0
case $(ps -o stat= -p "$pid") in
  T*) kill -CONT "$pid" && speech-state.sh play ;;
  *)  kill -STOP "$pid" && speech-state.sh paused ;;
esac
