# Quickshell config for SwayFX on Void Linux

## Install
    mv ~/.config/quickshell ~/.config/quickshell.bak     # keep your old config
    unzip quickshell-config.zip -d ~/.config/            # creates ~/.config/quickshell
    mkdir -p ~/bg	                                 # put .jpg / .png wallpapers here
    qs

## Void packages
    sudo xbps-install -S awww matugen playerctl iproute2 mpv-mpris dbus NetworkManager bluez blueman \
        brightnessctl pulseaudio-utils network-manager-applet
playerctl is optional. Nerd Font "Symbols Nerd Font" and Fira Code are needed, as before.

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
    shell.qml   brings everything together, defines IPC commands
    bar/        the top bar
    widgets/    one file per widget
    popups/     calendar, quick settings, media player, theme switcher, settings
    services/   system polling, media, wallpapers, popup state
    config/     theme colours and saved settings
    scripts/    awww, matugen and network helpers
    matugen/    Quickshell colour template
