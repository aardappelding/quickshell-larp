#!/bin/sh
# Runs the tests: sh tests/run.sh
# The services are loaded for real, in a throwaway home folder and with the system
# commands they call replaced by stubs that only write down how they were called.
here=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT
fail=0

echo "== text"
python3 "$here/tests/test_text_format.py" "$here" || fail=1

echo "== calendar script"
python="$here/.venv/bin/python"; [ -x "$python" ] || python="$HOME/.config/quickshell/.venv/bin/python"
if [ -x "$python" ]; then PYTHONDONTWRITEBYTECODE=1 "$python" "$here/tests/test_gcal_sync.py" 2>&1 | tail -n 25 | tee "$tmp/py"; grep -q '^OK' "$tmp/py" || fail=1
else echo "skipped: no Python environment for the calendar"; fi

echo "== services"
mkdir -p "$tmp/shell/.venv/bin" "$tmp/bin" "$tmp/home/.config/sway" "$tmp/run"; chmod 700 "$tmp/run"
for d in bar config lockscreen popups services settings widgets scripts pam; do cp -r "$here/$d" "$tmp/shell/"; done
cp "$here/tests/shell.qml" "$tmp/shell/shell.qml"
cat > "$tmp/bin/stub" <<'STUB'
#!/bin/bash
name=${0##*/}
line=$name; for a in "$@"; do line+=$'\t'${a//$'\n'/ }; done
echo "$line" >> "$STUB_LOG"   # in one go: several may write at once
case "$name" in
    pactl) [ "$1" = subscribe ] && exec sleep 60; [ "$1" = set-sink-volume ] && sleep 0.05 ;;
    nmcli) [ "$1" = monitor ] && exec sleep 60 ;;
    gdbus|wl-paste) exec sleep 60 ;;
    python) cat "$STUB_REPLY" 2>/dev/null ;;
esac
exit 0
STUB
chmod +x "$tmp/bin/stub"
for c in swaymsg notify-send nmcli bluetoothctl brightnessctl pactl cliphist wl-paste wl-copy sudo loginctl elogind-inhibit \
         fprintd-list gdbus awww matugen date vmstat free fc-list; do ln -s stub "$tmp/bin/$c"; done
cp "$tmp/bin/stub" "$tmp/shell/.venv/bin/python"
printf '#!/bin/sh\nexit 0\n' > "$tmp/shell/scripts/greeter-sync.sh"
env -u WAYLAND_DISPLAY -u DISPLAY -u SWAYSOCK -u I3SOCK -u DBUS_SESSION_BUS_ADDRESS \
    HOME="$tmp/home" XDG_RUNTIME_DIR="$tmp/run" XDG_STATE_HOME="$tmp/home/.local/state" XDG_CACHE_HOME="$tmp/home/.cache" \
    XDG_CONFIG_HOME="$tmp/home/.config" PATH="$tmp/bin:$PATH" STUB_LOG="$tmp/calls" STUB_REPLY="$tmp/reply" \
    DBUS_SYSTEM_BUS_ADDRESS="unix:path=$tmp/none" QT_QPA_PLATFORM=offscreen \
    timeout 50 quickshell -p "$tmp/shell" > "$tmp/log" 2>&1
sed 's/\x1b\[[0-9;]*m//g' "$tmp/log" | grep -oE '(PASS|FAIL|DONE) .*' | tee "$tmp/result"
if ! grep -q '^DONE' "$tmp/result"; then fail=1; echo "the test shell did not finish:"; sed 's/\x1b\[[0-9;]*m//g' "$tmp/log" | grep -E 'ERROR|error|caused' | head -12; fi
grep -q '^FAIL' "$tmp/result" && fail=1
[ $fail = 0 ] && echo "all good" || echo "something failed"
exit $fail
