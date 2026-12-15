#!/bin/sh

if pgrep -x polybar >/dev/null; then
    pkill -x polybar
    while pgrep -x polybar >/dev/null; do sleep 0.05; done
fi

polybar main &
