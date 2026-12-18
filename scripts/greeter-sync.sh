#!/bin/sh
# usage: greeter-sync.sh <wallpaper> <use24h> <accent>
# Copies what the login screen needs into /var/lib/qs-greeter, which the
# greeter user can read (it cannot read your home folder).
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
chmod -f 644 "$dir"/* 2>/dev/null

cat > "$dir/greeter.json.tmp" <<JSON
{
    "user": "$(id -un)",
    "wallpaper": "$wall",
    "avatar": "avatar.png",
    "use24h": $2,
    "accent": "$3",
    "updated": $(date +%s)
}
JSON
mv "$dir/greeter.json.tmp" "$dir/greeter.json"
