#!/bin/sh
# usage: wallpaper.sh <image> <crop|fit|stretch|no>
if ! awww query >/dev/null 2>&1; then
    setsid -f awww-daemon >/dev/null 2>&1
    i=0
    while [ $i -lt 50 ] && ! awww query >/dev/null 2>&1; do sleep 0.1; i=$((i + 1)); done
fi
exec awww img "$1" --transition-type random --resize "$2"
