#!/bin/sh
# Toggle: stop any speech in progress, else read the clipboard aloud.
# Markdown symbols are stripped so they are not spoken. The trailing silence
# absorbs the cut-off that `say` applies to the end of Siri-voice audio.
# The tmux server has no locale, and pbpaste then emits text that say rejects
# as non-UTF-8 whenever the clipboard holds characters such as "→" or "—".
export LANG=en_US.UTF-8
if pkill -x say; then
  # A paused say acts on the kill only once it is continued.
  pkill -CONT -x say
  exit 0
fi
speech-state.sh play
{ pbpaste | sed -E 's/[#*`_>|]//g'; echo ' [[slnc 1500]]'; } | say
status=$?
speech-state.sh
# 143 is SIGTERM from the stop key: an expected end, not an error.
[ "$status" -eq 143 ] && exit 0
exit "$status"
