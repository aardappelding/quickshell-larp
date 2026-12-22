#!/bin/sh
# usage: greeter-sync.sh <wallpaper> <use24h> <accent> [clockStyle] [clockPosition] [loginPosition] [font]
# Copies what the login screen needs into /var/lib/qs-greeter, which the
# greeter user can read (it cannot read your home folder): the wallpaper,
# your picture, the lock screen settings and the lock screen font's files.
# The folder is created by greeter/install.sh; without it this does nothing.
dir=/var/lib/qs-greeter
[ -d "$dir" ] && [ -w "$dir" ] || exit 0

wall=""
if [ -n "$1" ] && [ -f "$1" ]; then
    ext=$(printf '%s' "${1##*.}" | tr 'A-Z' 'a-z')
    wall="wallpaper.$ext"
    if ! cmp -s "$1" "$dir/$wall" 2>/dev/null; then
        rm -f "$dir"/wallpaper.*
        cp "$1" "$dir/$wall.tmp" && mv "$dir/$wall.tmp" "$dir/$wall"
    fi
fi
if [ -f "$HOME/.face" ]; then
    cmp -s "$HOME/.face" "$dir/avatar.png" 2>/dev/null || { cp "$HOME/.face" "$dir/avatar.png.tmp" && mv "$dir/avatar.png.tmp" "$dir/avatar.png"; }
fi

# The lock screen font: copy every file of the family (all weights), so the
# greeter can load it even when it is only installed in your home folder.
font="${7:-}"
fonts_json=""
if [ -n "$font" ] && command -v fc-list >/dev/null; then
    mkdir -p "$dir/fonts"
    if [ "$(cat "$dir/fonts/.family" 2>/dev/null)" != "$font" ]; then
        rm -f "$dir"/fonts/*
        fc-list ":family=$font" file --format '%{file}\n' | sort -u | while IFS= read -r f; do
            [ -f "$f" ] && cp "$f" "$dir/fonts/"
        done
        printf '%s' "$font" > "$dir/fonts/.family"
    fi
    for f in "$dir"/fonts/*; do
        [ -f "$f" ] || continue
        name=$(basename "$f" | sed 's/\\/\\\\/g; s/"/\\"/g')
        fonts_json="$fonts_json${fonts_json:+, }\"fonts/$name\""
    done
    chmod -f 755 "$dir/fonts"; chmod -f 644 "$dir"/fonts/* 2>/dev/null
fi
chmod -f 644 "$dir"/*.png "$dir"/*.jpg "$dir"/*.jpeg "$dir"/*.webp "$dir"/greeter.json 2>/dev/null

esc() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
cat > "$dir/greeter.json.tmp" <<JSON
{
    "user": "$(id -un)",
    "wallpaper": "$wall",
    "avatar": "avatar.png",
    "use24h": $2,
    "accent": "$3",
    "clockStyle": "$(esc "${4:-large}")",
    "clockPosition": "$(esc "${5:-left}")",
    "loginPosition": "$(esc "${6:-left}")",
    "fontFamily": "$(esc "${font:-Red Hat Display}")",
    "fonts": [$fonts_json],
    "updated": $(date +%s)
}
JSON
chmod 644 "$dir/greeter.json.tmp"
mv "$dir/greeter.json.tmp" "$dir/greeter.json"
