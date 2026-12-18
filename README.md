# Quickshell LARP

A [Quickshell](https://quickshell.org) desktop for SwayFX on Void Linux.
A bar with popups, a full settings window, a notification daemon, a lock screen and a greetd
login screen, all following one colour theme (presets, or generated from the wallpaper with matugen).

Every screenshot below uses a different wallpaper and theme.

| | |
|---|---|
| ![Desktop with a notification (wallpaper colours)](screenshots/desktop.jpg) | ![Calendar with Google Calendar sync (Catppuccin)](screenshots/calendar.jpg) |
| **Desktop & notifications** (colours from the wallpaper) | **Calendar** with Google Calendar sync (Catppuccin) |
| ![Quick settings (Nord)](screenshots/quicksettings.jpg) | ![Media player (Ocean)](screenshots/media.jpg) |
| **Quick settings** (Nord) | **Media player** (Ocean) |
| ![Settings, wallpaper and theme (Rose Pine)](screenshots/settings-theme.jpg) | ![Settings, about (Gruvbox)](screenshots/settings-about.jpg) |
| **Settings: Wallpaper & Theme** (Rose Pine) | **Settings: About** (Gruvbox) |
| ![Reboot confirmation over a blurred screen](screenshots/power.jpg) | ![Lock screen clock](screenshots/lock.jpg) |
| **Reboot / power off confirmation** | **Lock screen** |
| ![Login screen](screenshots/login.jpg) | |
| **Login screen** (greetd) | |

## Features
- **Bar**: launcher, workspaces, CPU, temperature, memory, clock, media, volume, network, battery.
- **Calendar**: month view with week numbers, two-way Google Calendar sync (create, edit, delete,
  repeating events, alerts, colours) and desktop reminders for upcoming events.
- **Quick settings**: Wi-Fi and Bluetooth toggles with dropdown lists to switch network or device,
  brightness, volume, TLP power mode (AC / Battery / Auto), sleep, reboot and power off.
- **Settings window**: Network, Bluetooth, Audio, Bar, Wallpaper & Theme,
  Notifications, Profile picture and About.
- **Notifications**: built-in daemon with do-not-disturb and a choice of screen position.
- **Lock screen**: replaces swaylock; unlocks with fingerprint *or* password at the same time.
- **Login screen**: greetd greeter with the same look, your wallpaper and profile picture,
  fingerprint login and a session / power menu.
- **Reboot / power off**: confirmation in the middle of a blurred screen, usable with arrow keys and Enter.
- **Themes**: Ocean, Catppuccin, Gruvbox, Nord, Rose Pine, or colours generated from the wallpaper.

## Install
    mv ~/.config/quickshell ~/.config/quickshell.bak     # keep your old config
    git clone https://github.com/aardappelding/quickshell-larp.git ~/.config/quickshell
    mkdir -p ~/bg                                        # put .jpg / .png wallpapers here
    qs

## Void packages
    sudo xbps-install -S awww matugen iproute2 mpv-mpris dbus NetworkManager bluez \
        brightnessctl pulseaudio-utils network-manager-applet python3 libnotify \
        ImageMagick zenity fprintd tlp greetd cage
Fonts: "Symbols Nerd Font", Fira Code and Red Hat Display (lock and login screen).

## ~/.config/sway/config
    exec quickshell
    bindsym $mod+c exec qs ipc call quicksettings toggle
    bindsym $mod+p exec qs ipc call mediaplayer toggle
    bindsym $mod+t exec qs ipc call themeswitcher toggle      # opens Settings > Wallpaper & Theme
    bindsym $mod+s exec qs ipc call settings toggle
    bindsym $mod+l exec qs ipc call lock lock
    bindsym $mod+k exec qs ipc call quicksettings toggleBluetooth
    bindsym XF86AudioPlay exec qs ipc call mediaplayer playPause
    bindsym XF86AudioNext exec qs ipc call mediaplayer next
    bindsym XF86AudioPrev exec qs ipc call mediaplayer previous

    # Blur behind the reboot / power off confirmation (SwayFX)
    layer_effects "quickshell-power" blur enable
Change keys that clash with your existing binds ($mod+s is "layout stacking" by default).
Remove any `output * bg ...` line: swaybg would cover or replace the awww wallpaper.

Other IPC calls: `qs ipc call settings open <page>` (network, bluetooth, audio, bar, wallpaper,
notifications, profile, about), `qs ipc call power reboot` / `poweroff`.

## Lock screen
`qs ipc call lock lock` locks the session (ext-session-lock). Fingerprint and password are checked
side by side with the PAM files in `pam/`, so either one unlocks. Enroll a finger with
`fprintd-enroll`. swaylock is no longer needed.

## Login screen (greetd)
Login screen runs on greetd inside cage:

    sudo sh ~/.config/quickshell/greeter/install.sh

This installs greetd and cage if needed, copies the greeter to `/etc/greetd/qs-greeter`, installs
`/etc/pam.d/greetd` (fingerprint first; typing a password skips the reader) and enables greetd.
Run it again after changing the greeter. The greeter user can't read your home folder, so your
session copies the wallpaper, profile picture and clock format to `/var/lib/qs-greeter`.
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
.venv/bin/pip install google-api-python-client google-auth-httplib2 google-auth-oauthlib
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
    .venv/        Python virtual environment for gcal_sync.py (gitignored)
