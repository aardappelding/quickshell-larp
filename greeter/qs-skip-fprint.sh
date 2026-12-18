#!/bin/sh
# Called by PAM (as root) before the fingerprint step in /etc/pam.d/greetd.
# The greeter creates this flag when you type a password while the reader is
# waiting; succeeding here makes PAM skip pam_fprintd. Skipping a "sufficient"
# step can only make login stricter, so anyone creating the flag is harmless.
flag=/tmp/qs-greeter-password
if [ -e "$flag" ] || [ -L "$flag" ]; then
    rm -f "$flag"
    exit 0
fi
exit 1
