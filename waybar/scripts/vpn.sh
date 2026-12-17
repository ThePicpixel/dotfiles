#!/bin/sh
# Waybar VPN module backed by NetworkManager (WireGuard and classic VPNs).
#   vpn.sh          -> print JSON status for waybar
#   vpn.sh toggle   -> bring the VPN up/down
# Set VPN_NAME to pick a connection; defaults to the first wireguard/vpn one.

active_vpn() {
    nmcli -t -f NAME,TYPE con show --active \
        | awk -F: '$2=="wireguard" || $2=="vpn" {print $1; exit}'
}

default_vpn() {
    if [ -n "$VPN_NAME" ]; then echo "$VPN_NAME"; return; fi
    nmcli -t -f NAME,TYPE con show \
        | awk -F: '$2=="wireguard" || $2=="vpn" {print $1; exit}'
}

# Font Awesome padlock glyphs (U+F023 lock, U+F3C1 lock-open)
LOCK=$(printf '\357\200\243')
UNLOCK=$(printf '\357\217\201')

case "$1" in
    toggle)
        name=$(active_vpn)
        if [ -n "$name" ]; then
            nmcli con down id "$name"
        else
            name=$(default_vpn)
            [ -n "$name" ] && nmcli con up id "$name"
        fi
        pkill -RTMIN+8 waybar
        ;;
    *)
        name=$(active_vpn)
        if [ -n "$name" ]; then
            printf '{"text":"%s  %s","tooltip":"VPN on: %s (click to disconnect)","class":"on"}\n' "$LOCK" "$name" "$name"
        else
            printf '{"text":"%s  off","tooltip":"VPN off: %s (click to connect)","class":"off"}\n' "$UNLOCK" "$(default_vpn)"
        fi
        ;;
esac
