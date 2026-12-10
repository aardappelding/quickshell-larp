# Quickshell config for SwayFX on Void Linux

## Images
<img width="2560" height="1600" alt="main-desktop" src="https://github.com/user-attachments/assets/6cf2bf6b-7645-4298-8ceb-3fd56f0fb22c" />
<img width="2560" height="1600" alt="calendar" src="https://github.com/user-attachments/assets/87a4182e-d0db-4ed7-93ad-f6ee8d1fd7e0" />
<img width="2560" height="1600" alt="media" src="https://github.com/user-attachments/assets/261452be-ae08-4725-b141-e5ca83766a58" />
<img width="2560" height="1600" alt="theme-switcher" src="https://github.com/user-attachments/assets/9fbfff08-5744-4d5a-807a-b05681e6c0f8" />
<img width="2560" height="1600" alt="quicksettings" src="https://github.com/user-attachments/assets/34e70d42-2941-4561-bf6d-a2215e6cc25f" />
<img width="2560" height="1600" alt="settings" src="https://github.com/user-attachments/assets/25f70568-352b-49f1-9189-bf632a460f40" />

## Install
    mv ~/.config/quickshell ~/.config/quickshell.bak     # keep your old config
    git clone https://github.com/aardappelding/quickshell-larp.git ~/.config/quickshell
    mkdir -p ~/bg                                        # put .jpg / .png wallpapers here
    qs

## Void packages
    sudo xbps-install -S awww matugen playerctl iproute2 mpv-mpris dbus NetworkManager bluez blueman \
        brightnessctl pulseaudio-utils network-manager-applet python3
`playerctl` is optional. Nerd Font "Symbols Nerd Font" and Fira Code are needed, as before.

## ~/.config/sway/config
    exec qs
    bindsym $mod+c exec qs ipc call quicksettings toggle
    bindsym $mod+p exec qs ipc call mediaplayer toggle
    bindsym $mod+t exec qs ipc call themeswitcher toggle
    bindsym $mod+s exec qs ipc call settings toggle
    bindsym $mod+k exec qs ipc call quicksettings toggleBluetooth
    bindsym XF86AudioPlay exec qs ipc call mediaplayer playPause
    bindsym XF86AudioNext exec qs ipc call mediaplayer next
    bindsym XF86AudioPrev exec qs ipc call mediaplayer previous
Change keys that clash with your existing binds ($mod+s is "layout stacking" by default).
Remove any `output * bg ...` line: swaybg would cover or replace the awww wallpaper.

## Google Calendar sync
The calendar popup syncs two-way with Google Calendar (view, create, edit, and delete timed or all-day events) using a local Python virtual environment.

1. Create `.venv` and install the Google API client:
```sh
cd ~/.config/quickshell
python3 -m venv .venv
.venv/bin/pip install google-api-python-client google-auth-httplib2 google-auth-oauthlib
```

2. In [Google Cloud Console](https://console.cloud.google.com/), create a project, enable the **Google Calendar API**, create an **OAuth client ID** (**Desktop app**), and save the downloaded JSON to `~/.config/quickshell/secrets/credentials.json`. Set the OAuth consent screen publishing status to **In production** so tokens do not expire every 7 days.

3. Run the initial login once to authorize your account:
```sh
.venv/bin/python scripts/gcal_sync.py list
```
The refresh token is stored outside the repo at `~/.local/state/quickshell/gcal_token.json` (`secrets/` and `.venv/` are gitignored). Events sync automatically when the popup opens and every 5 minutes.

## Media players
MPRIS needs a D-Bus session bus. If you start sway from a TTY, use: `dbus-run-session sway`
- Firefox, Chromium (YouTube, SoundCloud web): built in
- Spotify: built in
- mpv: needs mpv-mpris. If it doesn't appear, link the plugin's mpris.so into ~/.config/mpv/scripts/
- Audacious: enable the MPRIS plugin under Settings > Plugins

## Themes and wallpapers
Wallpapers are set with `awww img --transition-type random` (awww-daemon is started if needed).
Pick a preset, or select "Wallpaper" to run matugen on the chosen image using your own ~/.config/matugen/config.toml.
Its [templates.quickshell] section must use quickshell/matugen/colors.json as input and
~/.cache/quickshell-matugen/colors.json as output.
"Ocean" is your original scheme. Settings are saved automatically (settings.json in Quickshell's state directory).

## Layout
    shell.qml   
    bar/        
    widgets/    
    popups/     calendar (with Google Calendar agenda & editor), quick settings, media player, theme switcher, settings
    services/   system polling, media, wallpapers, Google Calendar sync, popup state
    config/     theme colours and saved settings
    scripts/    awww, matugen, network, and Google Calendar sync helpers
    matugen/    Quickshell colour template
    secrets/    local OAuth credentials.json (gitignored)
    .venv/      Python virtual environment for gcal_sync.py (gitignored)
