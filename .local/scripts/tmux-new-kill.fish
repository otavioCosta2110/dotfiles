#!/usr/bin/env fish

set -g session "temp_$fish_pid"

function cleanup --on-signal HUP --on-signal INT --on-signal TERM --on-event fish_exit
    tmux kill-session -t $session 2>/dev/null
end

# 1. 'destroy-unattached on' ensures tmux destroys the session if the window closes
# 2. No 'exec' so Fish stays active to trigger cleanup on exit
tmux new-session -A -s $session \; set-option destroy-unattached on

cleanup
