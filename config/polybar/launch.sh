#!/usr/bin/env bash

# Kill existing polybar instances only if running
if pgrep -u $UID -x polybar >/dev/null 2>&1; then
    killall polybar
    while pgrep -u $UID -x polybar >/dev/null; do sleep 0.2; done
fi

polybar main &
