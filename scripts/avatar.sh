#!/bin/sh
# usage: avatar.sh <image>   crops the image to a 512px square and saves it as ~/.face
set -e
tmp="$HOME/.face.tmp.png"
magick "$1" -auto-orient -resize 512x512^ -gravity center -extent 512x512 "$tmp"
mv "$tmp" "$HOME/.face"
