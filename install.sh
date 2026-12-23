#!/usr/bin/env bash
# Quickshell LARP installer for Void Linux + SwayFX.
#
#   git clone https://github.com/aardappelding/quickshell-larp.git
#   cd quickshell-larp && ./install.sh
#
# Run it as your normal user; it uses sudo where root is needed and asks before
# every optional step. Safe to run again: each step checks what is already done.
#
# Options:
#   -y, --yes        answer yes to every question (default choices)
#   --no-packages    skip installing packages
#   --dry-run        only print what would be done
#   -h, --help       show this help

set -euo pipefail

REPO_URL="https://github.com/aardappelding/quickshell-larp.git"
TARGET="$HOME/.config/quickshell"
SWAY_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/sway/config"
MATUGEN_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/matugen/config.toml"
# One exact version of the font, so its checksum can be checked.
FONT_URL="https://github.com/google/fonts/raw/105f8a8f7b4a7a48cf21cd39bb11a2d14f920fd6/ofl/redhatdisplay/RedHatDisplay%5Bwght%5D.ttf"
FONT_SHA256="46c9d4c4a2415e7e72020b318f5cda2bcbc9018d78b1a67e480a76d8d6e4b379"

PACKAGES=(
    # shell and compositor
    quickshell swayfx
    # wallpaper and colours
    awww matugen ImageMagick
    # app launcher: icons and clipboard history
    papirus-icon-theme cliphist wl-clipboard
    # VPN profiles
    wireguard-tools
    # system info, network, bluetooth, audio, brightness
    iproute2 NetworkManager network-manager-applet bluez pulseaudio-utils brightnessctl
    # notifications, dialogs, links, screenshots in README
    libnotify zenity xdg-utils dbus elogind polkit glib
    # media players
    mpv-mpris
    # fingerprint, power modes, login screen
    fprintd tlp greetd cage
    # calendar sync
    python3
    # fonts
    nerd-fonts-symbols-ttf font-firacode noto-fonts-emoji
)

YES=0; DRY=0; PKGS=1
for arg in "$@"; do
    case "$arg" in
        -y|--yes) YES=1 ;;
        --dry-run) DRY=1 ;;
        --no-packages) PKGS=0 ;;
        -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Unknown option: $arg (see --help)"; exit 1 ;;
    esac
done

# ---------- helpers ----------
if [ -t 1 ]; then B=$'\e[1m'; G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; C=$'\e[36m'; N=$'\e[0m'; else B= G= Y= R= C= N=; fi
step()  { printf '\n%s==> %s%s\n' "$B$C" "$*" "$N"; }
ok()    { printf '  %s✓%s %s\n' "$G" "$N" "$*"; }
warn()  { printf '  %s!%s %s\n' "$Y" "$N" "$*"; }
die()   { printf '%sError:%s %s\n' "$R" "$N" "$*" >&2; exit 1; }
run()   { if [ "$DRY" = 1 ]; then printf '  %s[dry-run]%s %s\n' "$Y" "$N" "$*"; else "$@"; fi; }
# ask "question" [default y|n]
ask() {
    local def="${2:-y}" reply hint="[Y/n]"
    [ "$def" = n ] && hint="[y/N]"
    if [ "$YES" = 1 ]; then [ "$def" = y ]; return; fi
    read -r -p "  $1 $hint " reply </dev/tty || reply=""
    reply="${reply:-$def}"
    [[ "$reply" =~ ^[Yy] ]]
}

[ "$(id -u)" -ne 0 ] || die "run this as your normal user, not with sudo (it asks for sudo itself)."
command -v sudo >/dev/null || die "sudo is needed."
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"

printf '%sQuickshell LARP installer%s\n' "$B" "$N"
[ "$DRY" = 1 ] && warn "dry run: nothing will be changed"

# ---------- 1. config files ----------
step "Config files in $TARGET"
if [ "$HERE" = "$TARGET" ]; then
    ok "already running from $TARGET"
else
    if [ -e "$TARGET" ]; then
        warn "$TARGET already exists"
        ask "Move it to $TARGET.bak-$STAMP and install this one?" y || die "stopped; nothing was changed."
        run mv "$TARGET" "$TARGET.bak-$STAMP"
        ok "old config kept in $TARGET.bak-$STAMP"
    fi
    run mkdir -p "$(dirname "$TARGET")"
    if [ -f "$HERE/shell.qml" ]; then
        run cp -a "$HERE" "$TARGET"
        # A Python environment only works where it was created.
        run rm -rf "$TARGET/.venv" "$TARGET/scripts/__pycache__"
    else
        run git clone "$REPO_URL" "$TARGET"
    fi
    ok "installed to $TARGET"
fi
SRC="$TARGET"; [ "$DRY" = 1 ] && SRC="$HERE"
run chmod +x "$SRC"/scripts/*.sh "$SRC"/greeter/*.sh 2>/dev/null || true

# ---------- 2. packages ----------
step "Packages"
if [ "$PKGS" = 0 ]; then
    warn "skipped (--no-packages)"
elif ! command -v xbps-install >/dev/null; then
    warn "not Void Linux: install these yourself (names may differ):"
    printf '    %s\n' "${PACKAGES[*]}"
else
    missing=()
    for p in "${PACKAGES[@]}"; do xbps-query "$p" >/dev/null 2>&1 || missing+=("$p"); done
    if [ ${#missing[@]} -eq 0 ]; then
        ok "all ${#PACKAGES[@]} packages are installed"
    else
        echo "  Missing: ${missing[*]}"
        if ask "Install them with xbps-install?" y; then
            run sudo xbps-install -Sy "${missing[@]}"
            ok "packages installed"
        else
            warn "skipped; some features will not work without them"
        fi
    fi
fi

# ---------- 3. services ----------
step "Services (runit)"
if [ -d /etc/sv ] && [ -d /var/service ]; then
    for sv in dbus elogind polkitd bluetoothd tlp; do
        if [ ! -d "/etc/sv/$sv" ]; then continue; fi
        if [ -e "/var/service/$sv" ]; then ok "$sv is enabled"; continue; fi
        # elogind and polkitd can also be started on demand by D-Bus
        if pgrep -x "${sv}-daemon" >/dev/null || pgrep -x "$sv" >/dev/null; then ok "$sv is running"; continue; fi
        if ask "Enable the $sv service?" y; then run sudo ln -s "/etc/sv/$sv" /var/service/; ok "$sv enabled"; fi
    done
    if [ -d /etc/sv/NetworkManager ] && [ ! -e /var/service/NetworkManager ]; then
        warn "NetworkManager is not enabled. The Wi-Fi menus need it, but it conflicts with"
        warn "dhcpcd / wpa_supplicant / iwd services: disable those first if you use them."
        if ask "Enable NetworkManager now?" n; then run sudo ln -s /etc/sv/NetworkManager /var/service/; ok "NetworkManager enabled"; fi
    else
        ok "NetworkManager is enabled"
    fi
else
    warn "no runit service directory found; enable dbus, polkit, bluetooth, NetworkManager and tlp yourself"
fi

# ---------- 4. fonts and folders ----------
step "Fonts and folders"
if fc-list : family 2>/dev/null | grep -i "Red Hat Display" >/dev/null; then
    ok "Red Hat Display is installed"
elif ask "Download the Red Hat Display font (used on the lock and login screen)?" y; then
    if [ "$DRY" = 1 ]; then echo "  [dry-run] download $FONT_URL to ~/.local/share/fonts"
    else
        tmp=$(mktemp)
        if curl -fsSL -o "$tmp" "$FONT_URL" && echo "$FONT_SHA256  $tmp" | sha256sum -c --status; then
            mkdir -p "$HOME/.local/share/fonts"
            install -m 644 "$tmp" "$HOME/.local/share/fonts/RedHatDisplay[wght].ttf"
            fc-cache -f "$HOME/.local/share/fonts" >/dev/null
            ok "font installed to ~/.local/share/fonts"
        else
            warn "the font could not be downloaded, or is not the expected file; skipped"
        fi
        rm -f "$tmp"
    fi
fi
if [ -d "$HOME/bg" ]; then ok "~/bg exists ($(find "$HOME/bg" -maxdepth 1 -type f | wc -l) files)"
else run mkdir -p "$HOME/bg"; ok "created ~/bg: put .jpg / .png wallpapers there"; fi
if [ -f "$HOME/.face" ]; then ok "profile picture ~/.face found"
else warn "no ~/.face yet: pick a profile picture later in Settings > Profile"; fi

# ---------- 5. sway config ----------
step "Sway config ($SWAY_CONFIG)"
START="sh ~/.config/quickshell/scripts/start.sh"
SWAY_BLOCK="# >>> quickshell-larp >>>
# Added by quickshell-larp install.sh. Remove this block to undo.
# Starts the shell, and starts it again after a crash.
exec_always $START
bindsym \$mod+c exec qs ipc call quicksettings toggle
bindsym \$mod+p exec qs ipc call mediaplayer toggle
bindsym \$mod+t exec qs ipc call themeswitcher toggle
bindsym \$mod+s exec qs ipc call settings toggle
bindsym \$mod+l exec qs ipc call lock lock
bindsym \$mod+n exec qs ipc call notifications toggle
# App launcher (replaces rofi / wofi on Super+D)
set \$menu qs ipc call launcher toggle
bindsym \$mod+d exec qs ipc call launcher toggle
bindsym \$mod+k exec qs ipc call quicksettings toggleBluetooth
bindsym XF86AudioPlay exec qs ipc call mediaplayer playPause
bindsym XF86AudioNext exec qs ipc call mediaplayer next
bindsym XF86AudioPrev exec qs ipc call mediaplayer previous
# Blur behind the power confirmation and password prompt (SwayFX)
layer_effects \"quickshell-power\" blur enable
layer_effects \"quickshell-polkit\" blur enable
# Shortcuts changed in Settings > Shortcuts (written by the shell)
include ~/.config/sway/quickshell-shortcuts.conf
# Mouse, touchpad, keyboard and cursor changed in Settings (written by the shell)
include ~/.config/sway/quickshell-input.conf
# Monitors and their workspaces from Settings > Screen (written by the shell)
include ~/.config/sway/outputs
include ~/.config/sway/workspaces
# <<< quickshell-larp <<<"
# A line that starts the shell: directly (older installs), or through start.sh.
OLD_START="^[[:space:]]*exec(_always)?[[:space:]]+(qs|quickshell)([[:space:]]+(-n|--no-duplicate))?[[:space:]]*\$"
STARTS_SHELL="$OLD_START|^[[:space:]]*exec(_always)?[[:space:]].*quickshell/scripts/start\.sh"
if [ ! -f "$SWAY_CONFIG" ]; then
    warn "no sway config found. Copy /etc/sway/config to $SWAY_CONFIG first, then run this again."
elif grep -q ">>> quickshell-larp >>>" "$SWAY_CONFIG"; then
    ok "quickshell block already present"
elif grep -qE "$STARTS_SHELL" "$SWAY_CONFIG"; then
    ok "sway already starts Quickshell; not touching it (see README for the keybinds)"
else
    # Lines that would clash with the new block
    clashes=$(grep -nE '^[[:space:]]*bindsym[[:space:]]+(--[a-z-]+[[:space:]]+)*\$mod\+(c|p|t|s|l|n|k|d)[[:space:]]' "$SWAY_CONFIG" || true)
    bars=$(grep -nE '^[[:space:]]*bar[[:space:]]*\{|^[[:space:]]*output[[:space:]]+\S+[[:space:]]+(bg|background)[[:space:]]' "$SWAY_CONFIG" || true)
    if ask "Add Quickshell's autostart and keybinds to your sway config? (a backup is made)" y; then
        run cp "$SWAY_CONFIG" "$SWAY_CONFIG.bak-$STAMP"
        if [ "$DRY" = 1 ]; then echo "  [dry-run] append the quickshell-larp block"; else printf '\n%s\n' "$SWAY_BLOCK" >> "$SWAY_CONFIG"; fi
        ok "added; backup in $SWAY_CONFIG.bak-$STAMP"
        if [ -n "$clashes" ]; then
            warn "these existing binds use the same keys; sway uses the last one, so remove or change them:"
            sed 's/^/      line /' <<< "$clashes"
        fi
        if [ -n "$bars" ]; then
            warn "remove or comment out these lines (swaybar / swaybg would cover Quickshell):"
            sed 's/^/      line /' <<< "$bars"
        fi
    fi
fi
# Older installs start the shell directly. Then nothing brings it back after a crash, which
# leaves you locked out if the screen was locked.
if [ -f "$SWAY_CONFIG" ] && grep -qE "$OLD_START" "$SWAY_CONFIG" \
    && ask "Let sway start Quickshell again after a crash? (changes one line, a backup is made)" y; then
    [ -f "$SWAY_CONFIG.bak-$STAMP" ] || run cp "$SWAY_CONFIG" "$SWAY_CONFIG.bak-$STAMP"
    run sed -i -E "s#$OLD_START#exec_always $START#" "$SWAY_CONFIG"
    ok "sway now uses scripts/start.sh"
fi
# Settings > Screen saves to these two files. Configs from an older install, or set up
# by hand, may not include them yet; without that the layout is lost at the next login.
if [ -f "$SWAY_CONFIG" ] && grep -qE "$STARTS_SHELL" "$SWAY_CONFIG"; then
    missing=""
    for f in outputs workspaces; do
        grep -qE "^[[:space:]]*include[[:space:]]+[\"']?([^[:space:]]*/)?$f[\"']?[[:space:]]*\$" "$SWAY_CONFIG" \
            || missing="${missing}include ~/.config/sway/$f"$'\n'
    done
    if [ -z "$missing" ]; then
        ok "monitor and workspace files are included"
    elif ask "Include the monitor files from Settings > Screen in your sway config? (a backup is made)" y; then
        [ -f "$SWAY_CONFIG.bak-$STAMP" ] || run cp "$SWAY_CONFIG" "$SWAY_CONFIG.bak-$STAMP"
        if [ "$DRY" = 1 ]; then echo "  [dry-run] add to $SWAY_CONFIG:"; sed '/^$/d; s/^/      /' <<< "$missing"
        else printf '\n# Monitors and their workspaces from Settings > Screen (quickshell-larp)\n%s' "$missing" >> "$SWAY_CONFIG"; fi
        ok "added; backup in $SWAY_CONFIG.bak-$STAMP"
    fi
fi
# The config includes these files; sway refuses a missing include, so start them empty.
for f in outputs workspaces; do
    MON_FILE="$(dirname "$SWAY_CONFIG")/$f"
    if [ -f "$SWAY_CONFIG" ] && [ ! -f "$MON_FILE" ]; then
        if [ "$DRY" = 1 ]; then echo "  [dry-run] create $MON_FILE"
        else printf '%s\n' "# Written by Quickshell (Settings > Screen)." > "$MON_FILE"; fi
        ok "created $MON_FILE"
    fi
done
IN_FILE="$(dirname "$SWAY_CONFIG")/quickshell-input.conf"
if [ -f "$SWAY_CONFIG" ] && [ ! -f "$IN_FILE" ]; then
    if [ "$DRY" = 1 ]; then echo "  [dry-run] create $IN_FILE"
    else printf '%s\n' "# Written by Quickshell (Settings > Mouse & touchpad, Keyboard). Changes here are overwritten." > "$IN_FILE"; fi
    ok "created $IN_FILE"
fi
SC_FILE="$(dirname "$SWAY_CONFIG")/quickshell-shortcuts.conf"
if [ -f "$SWAY_CONFIG" ] && [ ! -f "$SC_FILE" ]; then
    if [ "$DRY" = 1 ]; then echo "  [dry-run] create $SC_FILE"
    else printf '%s\n' "# Written by Quickshell (Settings > Shortcuts). Changes here are overwritten." \
        'mode "quickshell-record" {' '    bindsym --release Mod4+Escape mode default' '}' > "$SC_FILE"; fi
    ok "created $SC_FILE"
fi

# ---------- 6. matugen ----------
step "Matugen (colours from the wallpaper)"
if [ -f "$MATUGEN_CONFIG" ] && grep -q '^\[templates\.quickshell\]' "$MATUGEN_CONFIG"; then
    ok "[templates.quickshell] is set up"
elif ask "Add the Quickshell template to $MATUGEN_CONFIG?" y; then
    run mkdir -p "$(dirname "$MATUGEN_CONFIG")"
    [ -f "$MATUGEN_CONFIG" ] && run cp "$MATUGEN_CONFIG" "$MATUGEN_CONFIG.bak-$STAMP"
    if [ "$DRY" = 1 ]; then echo "  [dry-run] append [templates.quickshell]"; else
        printf "\n[templates.quickshell]\ninput_path = '~/.config/quickshell/matugen/colors.json'\noutput_path = '~/.cache/quickshell-matugen/colors.json'\n" >> "$MATUGEN_CONFIG"
    fi
    ok "template added"
fi

# ---------- 7. optional: TLP power mode switch ----------
step "TLP power mode switch (optional)"
SUDOERS=/etc/sudoers.d/zz-tlp-quickshell
if sudo -n -l /usr/sbin/tlp start >/dev/null 2>&1 || sudo -n -l /usr/bin/tlp start >/dev/null 2>&1; then
    ok "sudo rule for tlp is in place"
elif ask "Let quick settings switch TLP modes (AC / Battery / Auto) without a password?" y; then
    tmp=$(mktemp)
    {
        echo "# Installed by quickshell-larp install.sh: lets quick settings switch TLP modes."
        echo "$USER ALL=(root) NOPASSWD: /usr/sbin/tlp ac, /usr/sbin/tlp bat, /usr/sbin/tlp start, /usr/bin/tlp ac, /usr/bin/tlp bat, /usr/bin/tlp start"
    } > "$tmp"
    if run sudo visudo -cf "$tmp" >/dev/null; then
        run sudo install -m 440 -o root -g root "$tmp" "$SUDOERS"
        ok "rule installed to $SUDOERS"
    else
        warn "the generated rule did not pass visudo; skipped"
    fi
    rm -f "$tmp"
fi

# ---------- fingerprint reader after a suspend ----------
step "Fingerprint reader after a suspend"
HOOK=/etc/elogind/system-sleep/50-fprintd
if ! command -v fprintd-verify >/dev/null; then ok "fprintd is not installed, nothing to do"
elif cmp -s "$SRC/system/fprintd-sleep.sh" "$HOOK"; then ok "sleep hook is installed"
elif ask "Restart fprintd around a suspend, so the fingerprint reader keeps working?" y; then
    run sudo install -D -m 755 -o root -g root "$SRC/system/fprintd-sleep.sh" "$HOOK"
    ok "installed to $HOOK"
fi

# ---------- 8. optional: login screen ----------
step "Login screen with greetd (optional)"
if [ -f /etc/greetd/qs-greeter/shell.qml ]; then
    ok "already installed (run greeter/install.sh with sudo again after updates)"
elif ask "Install the Quickshell login screen? It replaces your current display manager on next boot." n; then
    scale=$(swaymsg -t get_outputs 2>/dev/null | python3 -c 'import json,sys; o=[x for x in json.load(sys.stdin) if x.get("active")]; print(o[0]["scale"] if o else 1)' 2>/dev/null || echo 1)
    read -r -p "  Screen scale for the login screen [$scale]: " s </dev/tty 2>/dev/null || s=""
    run sudo env QS_GREETER_SCALE="${s:-$scale}" sh "$SRC/greeter/install.sh"
    for dm in sddm lightdm gdm lxdm; do
        [ -e "/var/service/$dm" ] && warn "$dm is still enabled; disable it with: sudo rm /var/service/$dm"
    done
fi

# ---------- 9. optional: Google Calendar ----------
step "Google Calendar sync (optional)"
if [ -x "$SRC/.venv/bin/python" ]; then
    ok "Python environment exists"
elif ask "Set up the Python environment for Google Calendar sync?" n; then
    run python3 -m venv "$SRC/.venv"
    run "$SRC/.venv/bin/pip" install -q -r "$SRC/scripts/requirements.txt"
    ok "done. Next: put your OAuth credentials.json in $SRC/secrets/ (see README) and run:"
    echo "      $SRC/.venv/bin/python $SRC/scripts/gcal_sync.py list"
fi

# ---------- done ----------
step "Done"
echo "  Fingerprints: add them in Settings > Profile (Void button left of the workspaces)."
if pgrep -x sway >/dev/null && [ "$DRY" = 0 ]; then
    if pgrep -x quickshell >/dev/null || pgrep -x qs >/dev/null; then
        echo "  Quickshell is running and reloads by itself. Run 'swaymsg reload' for the new keybinds."
    elif ask "Start Quickshell now?" y; then
        swaymsg reload >/dev/null 2>&1 || true
        swaymsg exec "$START" >/dev/null
        ok "started"
    fi
else
    echo "  Log in to sway (or run: swaymsg reload) to start it."
fi
