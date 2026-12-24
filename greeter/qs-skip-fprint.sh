#!/bin/sh
# Called by PAM (as root) before the fingerprint step in /etc/pam.d/greetd.
# The greeter creates the flag when you type a password while the reader is
# waiting. If it is there already, succeeding here makes PAM skip pam_fprintd.
# Otherwise a watcher stays behind that ends the scan once the flag appears:
# without fprintd, pam_fprintd gives up at once and PAM asks for the password
# (D-Bus starts fprintd again when it is needed). Both can only make login
# stricter, so anyone creating the flag is harmless.
PATH=/usr/bin:/usr/sbin:/bin:/sbin
flag=/tmp/qs-greeter-password
asked() { [ -e "$flag" ] || [ -L "$flag" ]; }

if asked; then
    rm -f "$flag"
    exit 0
fi

login=$PPID   # greetd's process for this login attempt
(
    n=0
    # Three scans of 30 seconds at most (see pam-greetd).
    while [ $n -lt 500 ] && kill -0 "$login" 2>/dev/null; do
        if asked; then
            rm -f "$flag"
            pkill -x fprintd
            sleep 1
            pkill -x fprintd   # in case the scan was only just starting
            exit
        fi
        sleep 0.2
        n=$((n + 1))
    done
) </dev/null >/dev/null 2>&1 &
exit 1
