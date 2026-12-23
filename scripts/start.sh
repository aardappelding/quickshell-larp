#!/bin/sh
# Starts Quickshell from the sway config and starts it again after a crash. Without
# that, a crash while the screen is locked leaves you with no way to type a password.
# Safe to run again (sway does on every reload): the second one stops right away.
run="${XDG_RUNTIME_DIR:-/tmp}"
exec 9>"$run/quickshell-start.lock"
flock -n 9 || exit 0

quick=0
while :; do
    began=$(date +%s)
    # 9>&-: programs started from the shell must not keep the lock.
    quickshell -n "$@" 9>&-
    # 0: quit on purpose, or another copy is already running.
    [ $? -eq 0 ] && exit 0
    # sway itself is gone (logging out).
    [ -S "$run/${WAYLAND_DISPLAY:-wayland-1}" ] || exit 0
    # Give up when it keeps crashing right at the start.
    if [ $(($(date +%s) - began)) -lt 10 ]; then quick=$((quick + 1)); else quick=0; fi
    [ $quick -ge 5 ] && exit 1
    sleep 1
done
