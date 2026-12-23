# Quickshell LARP

A [Quickshell](https://quickshell.org) desktop for SwayFX on Void Linux.
A bar with popups, a full settings window, a notification daemon, a lock screen and a greetd
login screen, all following one colour theme (presets, or generated from the wallpaper with matugen).

The screenshots below show the different colour themes. With dynamic island on (the default),
popups grow out of the bar item that opens them.

| | |
|---|---|
| ![Desktop with a notification (wallpaper colours, segments bar)](screenshots/desktop.jpg) | ![App launcher growing out of the clock (Catppuccin, pills bar)](screenshots/launcher.jpg) |
| **Desktop & notifications** (colours from the wallpaper, segments bar) | **App launcher** growing out of the clock (Catppuccin, pills bar) |
| ![Calendar with Google Calendar sync (Gruvbox, solid bar)](screenshots/calendar.jpg) | ![Quick settings (Nord, segments bar)](screenshots/quicksettings.jpg) |
| **Calendar** with Google Calendar sync (Gruvbox, solid bar) | **Quick settings** (Nord, segments bar) |
| ![Notification center (Rose Pine, pills bar)](screenshots/notifications.jpg) | ![Media player (Ocean, solid bar)](screenshots/media.jpg) |
| **Notification center** (Rose Pine, pills bar) | **Media player** (Ocean, solid bar) |
| ![Settings, screen arrangement (wallpaper colours)](screenshots/settings-screen.jpg) | ![Settings, keyboard (Nord)](screenshots/settings-keyboard.jpg) |
| **Settings: Screen** – drag monitors into place (colours from the wallpaper) | **Settings: Keyboard** (Nord) |
| ![Settings search (Gruvbox)](screenshots/settings-search.jpg) | ![Settings, wallpaper and theme (wallpaper colours)](screenshots/settings-theme.jpg) |
| **Settings search** (Gruvbox) | **Settings: Wallpaper & Theme** (colours from the wallpaper) |
| ![Settings, about (Rose Pine)](screenshots/settings-about.jpg) | ![Settings, profile and fingerprints (Catppuccin)](screenshots/settings-profile.jpg) |
| **Settings: About** (Rose Pine) | **Settings: Profile & fingerprints** (Catppuccin) |
| ![Reboot confirmation over a blurred screen (Ocean)](screenshots/power.jpg) | ![Password prompt over a blurred screen (wallpaper colours)](screenshots/polkit.jpg) |
| **Reboot / power off confirmation** (Ocean) | **Password prompt** (polkit, colours from the wallpaper) |
| ![Lock screen clock](screenshots/lock.jpg) | ![Login screen](screenshots/login.jpg) |
| **Lock screen** | **Login screen** (greetd) |

### Bar styles
Pick one in Settings > Bar.

**Pills** (colours from the wallpaper): floating pills with a gap to the screen edges
![Pills bar](screenshots/bar-pills.png)

**Segments** (colours from the wallpaper): left, centre and right blocks against the screen edges
![Segments bar](screenshots/bar-segments.png)

**Solid** (Catppuccin): one bar across the full width
![Solid bar](screenshots/bar-solid.png)

## Features
- **Every screen**: a bar on each monitor. Popups open on the screen of the bar item you click,
  or for keybinds on the screen you work on.
- **Dynamic island**: popups and the launcher grow out of the bar item that opens them and fold
  back into it (switch it off in Settings > Appearance).
- **Bar**: three styles (pills, segments, solid). Void button (opens Settings), workspaces, CPU,
  temperature, memory, date and time with the notification bell, media, volume, network,
  a VPN icon while a VPN is connected, battery.
- **Calendar**: month view with week numbers, two-way Google Calendar sync (create, edit, delete,
  repeating events, alerts, colours) and desktop reminders for upcoming events.
- **Quick settings**: Wi-Fi and Bluetooth toggles with dropdown lists to switch network or device,
  brightness, volume, TLP power mode (AC / Battery / Auto), sleep, reboot and power off.
- **Settings window**: Network, Bluetooth, Audio, Screen, Mouse & touchpad, Keyboard, Bar,
  Appearance, Wallpaper & Theme, Notifications, Lock screen, Shortcuts, Profile (picture and
  fingerprints) and About. Search box at the top: it jumps to the setting and highlights it
  (`qs ipc call settings search <text>`).
- **VPN** (Settings > Network > VPN): import a WireGuard `.conf` file or make a WireGuard, IKEv2
  or L2TP/IPsec profile, connect and delete; WireGuard keys are generated for you. Profiles are
  kept by NetworkManager; no root needed. IKEv2 needs `NetworkManager-strongswan`, L2TP/IPsec
  needs `NetworkManager-l2tp` (restart NetworkManager after installing them). `qs ipc call settings open vpn` opens the tab.
- **Screen**: drag monitors into place, resolution, refresh rate, scale, rotation, adaptive sync
  and brightness. Risky changes undo themselves after 15 s unless you keep them. Workspaces
  follow the monitors from left to right (leftmost monitor has workspace 1), also when you plug
  one in. Saved to `~/.config/sway/outputs` and `workspaces`.
- **Mouse, touchpad and keyboard**: pointer speed and acceleration, tap to click, natural
  scrolling, disable while typing, scroll speed, left-handed, cursor theme and size; keyboard
  layouts and variants, layout switch key, Caps Lock and Compose key, Num Lock, key repeat.
  Only what you change is saved, to `~/.config/sway/quickshell-input.conf`.
- **Appearance**: pick any installed font (and one for the lock screen), font weight and size,
  corner rounding, background opacity (with blur), outer margin, spacing, and animation
  on/off and speed.
- **Shortcuts**: click a shortcut in Settings and press the new keys; it works right away and is
  saved to `~/.config/sway/quickshell-shortcuts.conf`.
- **Notifications**: built-in daemon with a notification center (grouped by app, clear one or all,
  action buttons), do-not-disturb, a choice of screen position, and an on/off switch per app.
- **Password prompt**: built-in polkit agent, so programs that need your password can ask for it.
- **App launcher**: Papirus icons, search as you type, pinned apps
  first (right-click or Ctrl+P), most used next. Tabs for open windows (focus or close them)
  and clipboard history (text and image previews, needs cliphist), and an emoji picker: search by
  name or keyword, browse by group (Ctrl+← →), recently used first, Enter copies. It needs a colour
  font Qt can draw: `noto-fonts-emoji`, or the one that comes with Firefox. Fully usable from the
  keyboard: arrows, PgUp PgDn, Enter, Tab / Ctrl+1-4 to switch tab, Shift+Del to close or remove, Esc.
- **Fingerprints**: add and delete fingers in Settings > Profile.
- **Lock screen**: unlocks with fingerprint *or* password at the same time. Four clock styles
  (large, stacked, analog, minimal), 12- or 24-hour time, clock and login position, with a live
  preview in Settings. Power off, reboot and suspend buttons (under the password field when the
  login is centred). The fingerprint reader starts again by itself after a suspend.
- **Login screen**: greetd greeter with your current wallpaper, profile picture and lock screen
  settings (clock, positions, font), fingerprint login and a session / power menu.
- **Reboot / power off**: confirmation in the middle of a blurred screen, usable with arrow keys and Enter.
- **Themes**: Ocean, Catppuccin, Gruvbox, Nord, Rose Pine, or colours generated from the wallpaper.

## Install
    git clone https://github.com/aardappelding/quickshell-larp.git
    cd quickshell-larp
    ./install.sh

Run it as your normal user on Void Linux; it uses sudo where needed and asks before each step.
It is safe to run again. What it does:

- copies the config to `~/.config/quickshell` (an existing one is moved to `quickshell.bak-<date>`)
- installs the missing packages below and enables the services they need
- installs the Red Hat Display font if it is missing, and creates `~/bg` for wallpapers
- adds autostart, keybinds and blur to your sway config (with a backup), and points out
  binds, `bar {}` blocks and `output * bg` lines that clash
- adds the Quickshell template to your matugen config
- optional: the sudo rule for TLP mode switching, the greetd login screen and the Google
  Calendar Python environment

Options: `-y` accepts every default, `--no-packages` skips xbps, `--dry-run` only shows what it
would do. The sections below describe the same steps for doing them by hand.

## Void packages
    sudo xbps-install -S awww matugen iproute2 mpv-mpris dbus NetworkManager bluez \
        brightnessctl pulseaudio-utils network-manager-applet python3 libnotify \
        ImageMagick zenity fprintd tlp greetd cage papirus-icon-theme cliphist wl-clipboard wireguard-tools \
        noto-fonts-emoji
Fonts: "Symbols Nerd Font", Fira Code and Red Hat Display (lock and login screen).

## ~/.config/sway/config
    exec_always sh ~/.config/quickshell/scripts/start.sh       # starts it again after a crash
    bindsym $mod+c exec qs ipc call quicksettings toggle
    bindsym $mod+p exec qs ipc call mediaplayer toggle
    bindsym $mod+t exec qs ipc call themeswitcher toggle      # opens Settings > Wallpaper & Theme
    bindsym $mod+s exec qs ipc call settings toggle
    bindsym $mod+l exec qs ipc call lock lock
    bindsym $mod+n exec qs ipc call notifications toggle
    set $menu qs ipc call launcher toggle                      # Super+D: app launcher
    bindsym $mod+k exec qs ipc call quicksettings toggleBluetooth
    bindsym XF86AudioPlay exec qs ipc call mediaplayer playPause
    bindsym XF86AudioNext exec qs ipc call mediaplayer next
    bindsym XF86AudioPrev exec qs ipc call mediaplayer previous

    # Blur behind the reboot / power off confirmation and password prompt (SwayFX)
    layer_effects "quickshell-power" blur enable
    layer_effects "quickshell-polkit" blur enable
    # Shortcuts and mouse / keyboard settings changed in Settings (keep these as the last lines)
    include ~/.config/sway/quickshell-shortcuts.conf
    include ~/.config/sway/quickshell-input.conf
    # Monitors and their workspaces from Settings > Screen
    include ~/.config/sway/outputs
    include ~/.config/sway/workspaces
Sway needs every included file to exist: `install.sh` creates them, or `touch` them yourself.

Change keys that clash with your existing binds ($mod+s is "layout stacking" by default).
Blur behind the bar, popups and settings is turned on by the shell itself, only while
Settings > Appearance > Background opacity is below 100%.
Remove any `output * bg ...` line: swaybg would cover or replace the awww wallpaper.

Other IPC calls: `qs ipc call settings open <page>` (network, bluetooth, audio, screen, mouse,
keyboard, bar, appearance, wallpaper, notifications, lock, shortcuts, profile, about),
`qs ipc call settings search <text>`, `qs ipc call notifications toggle` / `toggleDnd` / `clear`,
`qs ipc call launcher toggle` / `open apps|windows|clipboard|emoji`, `qs ipc call polkit cancel`, `qs ipc call power reboot` / `poweroff`.

## Lock screen
`qs ipc call lock lock` locks the session (ext-session-lock). It also locks before the computer
sleeps and after 10 minutes without input; change both in Settings > Lock screen.

Fingerprint and password are checked side by side with the PAM files in `pam/`, so either one
unlocks. After five fingers that don't match, only the password works. Add or delete fingers in
Settings > Profile.

fprintd can stop working after a suspend until it has been idle for 30 seconds; scans on the lock
screen and for sudo fail until then. This sleep hook (installed by `install.sh`) restarts it:

    sudo install -D -m 755 ~/.config/quickshell/system/fprintd-sleep.sh /etc/elogind/system-sleep/50-fprintd

Changes to the shell's files are not loaded while the screen is locked, as a reload would unlock
it. If Quickshell crashes, sway keeps the screen locked and `scripts/start.sh` brings the lock
screen back.

## Login screen (greetd)
Login screen runs on greetd inside cage:

    sudo sh ~/.config/quickshell/greeter/install.sh

This installs greetd and cage if needed, copies the greeter to `/etc/greetd/qs-greeter`, installs
`/etc/pam.d/greetd` (fingerprint first; typing a password skips the reader) and enables greetd.
Run it again after changing the greeter. The greeter user can't read your home folder, so your
session copies the wallpaper, profile picture, lock screen settings and the lock screen font
to `/var/lib/qs-greeter`.
The greeter scales itself with `QT_SCALE_FACTOR` in `greeter/config.toml` (1.25 by default).

## TLP power mode
Switching TLP modes needs root. This sudo rule allows only `tlp ac`, `tlp bat` and `tlp start`
without a password (sudo uses the last matching rule, so it must sort after `wheel`):

    sudo visudo -cf ~/.config/quickshell/system/tlp-quickshell.sudoers && sudo install -m 440 -o root -g root ~/.config/quickshell/system/tlp-quickshell.sudoers /etc/sudoers.d/zz-tlp-quickshell

Edit the user name in that file first.

## Google Calendar sync
The calendar popup syncs two-way with Google Calendar using a local Python virtual environment.

1. Create `.venv` and install the Google API client:
```sh
cd ~/.config/quickshell
python3 -m venv .venv
.venv/bin/pip install -r scripts/requirements.txt
```

2. In [Google Cloud Console](https://console.cloud.google.com/), create a project, enable the
**Google Calendar API**, create an **OAuth client ID** (**Desktop app**), and save the downloaded
JSON to `~/.config/quickshell/secrets/credentials.json`. Set the OAuth consent screen publishing
status to **In production** so the login doesn't expire every 7 days.

3. Run the first login once:
```sh
.venv/bin/python scripts/gcal_sync.py list
```
The token is stored at `~/.local/state/quickshell/gcal_token.json` (`secrets/` and `.venv/` are
gitignored). If it ever expires, the sign-in page opens by itself. Events sync every 5 minutes, and
their alerts show up as desktop notifications.

## Media players
MPRIS needs a D-Bus session bus. If you start sway from a TTY, use: `dbus-run-session sway`
- Firefox, Chromium (YouTube, SoundCloud web): built in
- Spotify: built in
- mpv: needs mpv-mpris. If it doesn't appear, link the plugin's mpris.so into ~/.config/mpv/scripts/
- Audacious: enable the MPRIS plugin under Settings > Plugins

## Themes and wallpapers
Wallpapers are set with `awww img --transition-type random` (awww-daemon is started if needed).
Pick a preset in Settings > Wallpaper & Theme, or select "Wallpaper" to run matugen on the chosen
image using your own ~/.config/matugen/config.toml. Its [templates.quickshell] section must use
quickshell/matugen/colors.json as input and ~/.cache/quickshell-matugen/colors.json as output.
Settings are saved automatically (settings.json in Quickshell's state directory).

## Layout
    shell.qml
    bar/          the top bar
    widgets/      pills, tiles, sliders, dropdowns and other building blocks
    popups/       calendar, quick settings, media player, settings window, notifications, power confirmation
    settings/     pages of the settings window
    lockscreen/   lock screen and the login UI shared with the greeter
    greeter/      greetd greeter, its config, PAM file and installer
    pam/          PAM files used by the lock screen
    services/     system state, network, Wi-Fi, Bluetooth, audio, TLP, calendar, notifications, profile
    config/       theme colours and saved settings
    scripts/      awww, matugen, network, system info, avatar, greeter sync and Google Calendar helpers
    system/       sudo rule for switching TLP modes
    matugen/      Quickshell colour template
    screenshots/  pictures used in this README
    secrets/      local OAuth credentials.json (gitignored)
    tests/        sh tests/run.sh checks the services and the calendar script
    .venv/        Python virtual environment for gcal_sync.py (gitignored)
