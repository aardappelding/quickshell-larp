#!/bin/sh
# Prints key=value lines about this machine for the About page.
export LC_ALL=C
. /etc/os-release 2>/dev/null
dmi=/sys/class/dmi/id
vendor=$(cat $dmi/sys_vendor 2>/dev/null)
# "LENOVO" -> "Lenovo"
case "$vendor" in *[a-z]*) ;; *) vendor=$(printf %s "$vendor" | awk '{print toupper(substr($0,1,1)) tolower(substr($0,2))}') ;; esac
model=$(cat $dmi/product_version 2>/dev/null)
[ -n "$model" ] && [ "$model" != "None" ] || model=$(cat $dmi/product_name 2>/dev/null)
echo "host=$(cat /etc/hostname 2>/dev/null || uname -n)"
echo "machine=$vendor $model"
echo "os=${PRETTY_NAME:-$(uname -o)}"
echo "kernel=$(uname -r)"
echo "cpu=$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ *//; s/(R)//g; s/(TM)//g; s/ CPU//; s/  */ /g') ($(nproc) threads)"
lspci 2>/dev/null | grep -iE 'vga|3d controller|display' | sed 's/.*: //; s/ (rev .*)//; s/Corporation //; s/Integrated Graphics Controller/Graphics/' | while read -r g; do echo "gpu=$g"; done
awk '/MemTotal/ {printf "memory=%.1f GiB\n", $2/1048576}' /proc/meminfo
df -h / | awk 'NR==2 {print "disk=" $3 " used of " $2 " (" $5 ")"}'
up=$(cut -d. -f1 /proc/uptime); d=$((up/86400)); h=$((up%86400/3600)); m=$((up%3600/60))
if [ $d -gt 0 ]; then echo "uptime=${d}d ${h}h ${m}m"; else echo "uptime=${h}h ${m}m"; fi
command -v swaymsg >/dev/null && echo "compositor=$(swaymsg -t get_version -r 2>/dev/null | sed -n 's/.*"human_readable": *"\([^"]*\)".*/SwayFX \1/p')"
echo "quickshell=$(quickshell --version 2>/dev/null | head -n1 | sed 's/ (.*//')"
echo "shell=$(basename "$(getent passwd "$(id -un)" | cut -d: -f7)")"
