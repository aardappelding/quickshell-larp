#!/bin/sh
# Prints key=value lines describing the active Wi-Fi, wired and VPN connections.
# vpn=<ip>|<type>|<name> comes once for every connected VPN.
export LC_ALL=C

ipv4() { ip -4 -o addr show dev "$1" scope global 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | paste -sd ' ' -; }
gateway() { ip -4 route show default dev "$1" 2>/dev/null | awk '{print $3; exit}'; }

wifi_done=0
eth_done=0
for path in /sys/class/net/*; do
    # physical devices only (skips lo, bridges, VPNs, containers)
    [ -e "$path/device" ] || continue
    dev=${path##*/}
    if [ -d "$path/wireless" ] || [ -e "$path/phy80211" ]; then
        [ $wifi_done = 0 ] || continue
        line=$(nmcli -t -f IN-USE,FREQ,SIGNAL,RATE,SSID dev wifi list ifname "$dev" --rescan no 2>/dev/null | grep '^\*' | head -n1)
        [ -n "$line" ] || continue
        wifi_done=1
        echo "wifi_dev=$dev"
        echo "wifi_freq=$(echo "$line" | cut -d: -f2 | awk '{print $1}')"
        echo "wifi_signal=$(echo "$line" | cut -d: -f3)"
        echo "wifi_rate=$(echo "$line" | cut -d: -f4)"
        echo "wifi_ssid=$(echo "$line" | cut -d: -f5- | sed 's/\\\(.\)/\1/g')"
        echo "wifi_ip=$(ipv4 "$dev")"
        echo "wifi_gw=$(gateway "$dev")"
    else
        [ $eth_done = 0 ] || continue
        [ "$(cat "$path/type" 2>/dev/null)" = 1 ] || continue
        [ "$(cat "$path/carrier" 2>/dev/null)" = 1 ] || continue
        eth_done=1
        echo "eth_dev=$dev"
        echo "eth_speed=$(cat "$path/speed" 2>/dev/null)"
        echo "eth_duplex=$(cat "$path/duplex" 2>/dev/null)"
        echo "eth_ip=$(ipv4 "$dev")"
        echo "eth_gw=$(gateway "$dev")"
    fi
done

nmcli -t -f UUID,TYPE,STATE,NAME connection show --active 2>/dev/null | while IFS= read -r line; do
    case $line in *:wireguard:activated:*|*:vpn:activated:*) ;; *) continue ;; esac
    uuid=${line%%:*}
    line=${line#*:}
    type=${line%%:*}
    name=$(printf '%s\n' "${line#*:*:}" | sed 's/\\\(.\)/\1/g')
    ip=$(nmcli -g IP4.ADDRESS,IP6.ADDRESS connection show "$uuid" 2>/dev/null | grep -m1 . | sed 's/ .*//; s/\\//g; s|/.*||')
    printf 'vpn=%s|%s|%s\n' "$ip" "$type" "$name"
done
