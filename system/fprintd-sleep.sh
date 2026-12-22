#!/bin/sh
# elogind sleep hook: installed as /etc/elogind/system-sleep/50-fprintd
#
# fprintd can come out of a suspend unable to use the reader. Every scan then fails
# (lock screen, login screen, sudo) until it has been idle for 30 seconds and quits.
# So stop it before sleeping and after waking up; D-Bus starts a fresh one when needed.
case "${1-}" in
    pre|post) pkill -x fprintd ;;
esac
exit 0
