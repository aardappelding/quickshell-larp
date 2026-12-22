#!/bin/sh
# Installs or updates the Quickshell greeter for greetd.
# Run:  sudo sh greeter/install.sh   (safe to run again after changes)
set -e
here=$(cd "$(dirname "$0")" && pwd)
repo=$(dirname "$here")
owner=${SUDO_USER:-$(logname 2>/dev/null || echo "")}

[ "$(id -u)" = 0 ] || { echo "Run with sudo." >&2; exit 1; }
[ -n "$owner" ] && [ "$owner" != root ] || { echo "Run with sudo from your own account." >&2; exit 1; }

command -v greetd >/dev/null || xbps-install -Sy greetd
command -v cage >/dev/null || xbps-install -Sy cage

# Greeter files (only the shared login UI, not your whole shell).
install -d -m 755 /etc/greetd/qs-greeter/lockscreen
install -m 644 "$here/shell.qml" /etc/greetd/qs-greeter/shell.qml
install -m 644 "$repo/lockscreen/LoginSurface.qml" "$repo/lockscreen/MenuButton.qml" "$repo/lockscreen/SleepWatch.qml" /etc/greetd/qs-greeter/lockscreen/
install -m 755 "$here/qs-skip-fprint.sh" /etc/greetd/qs-skip-fprint.sh

[ -f /etc/greetd/config.toml ] && [ ! -f /etc/greetd/config.toml.orig ] && cp /etc/greetd/config.toml /etc/greetd/config.toml.orig
# QS_GREETER_SCALE (e.g. 1 or 1.5) overrides the greeter's scale factor.
if [ -n "${QS_GREETER_SCALE:-}" ]; then
    sed "s/QT_SCALE_FACTOR=[0-9.]*/QT_SCALE_FACTOR=$QS_GREETER_SCALE/" "$here/config.toml" > /etc/greetd/config.toml
    chmod 644 /etc/greetd/config.toml
else
    install -m 644 "$here/config.toml" /etc/greetd/config.toml
fi

[ -f /etc/pam.d/greetd ] && [ ! -f /etc/pam.d/greetd.orig ] && cp /etc/pam.d/greetd /etc/pam.d/greetd.orig
install -m 644 "$here/pam-greetd" /etc/pam.d/greetd

# Restart fprintd around a suspend, so the fingerprint reader keeps working.
install -D -m 755 "$repo/system/fprintd-sleep.sh" /etc/elogind/system-sleep/50-fprintd

# Shared folder the greeter can read; your session copies the wallpaper,
# profile picture and settings into it.
install -d -m 755 -o "$owner" -g "$owner" /var/lib/qs-greeter
# Only seed it the first time; after that your session keeps it up to date.
[ -f /var/lib/qs-greeter/greeter.json ] || su "$owner" -c "sh '$repo/scripts/greeter-sync.sh' '' true '#8ad0ef'" || true

# The greeter user needs to reach the GPU and input devices.
id _greeter >/dev/null 2>&1 && usermod -aG video,input _greeter || true

# Enable greetd if it isn't yet (runit starts it right away).
[ -e /var/service/greetd ] || ln -s /etc/sv/greetd /var/service/greetd

echo "Greeter installed. Changes show at the next login screen."
