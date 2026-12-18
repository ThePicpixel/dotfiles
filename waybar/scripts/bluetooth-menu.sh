#!/bin/sh
# Waybar/rofi Bluetooth menu: power, connect/disconnect paired devices,
# share audio between headsets, open blueman to pair new devices.

ROFI="rofi -dmenu -i -theme rounded-nord-dark"
SHARE=~/.config/waybar/scripts/bt-audio-share.sh

powered() { bluetoothctl show | grep -q 'Powered: yes'; }

if ! powered; then
    choice=$(printf '  Turn Bluetooth on\n  Open Bluetooth manager\n' | $ROFI -p "Bluetooth")
    case "$choice" in
        *on)      bluetoothctl power on >/dev/null ;;
        *manager) blueman-manager & ;;
    esac
    exit 0
fi

# One line per paired device: "<mark> <name>\t<mac>"
devices=$(bluetoothctl devices Paired | while read -r _ mac name; do
    if bluetoothctl info "$mac" | grep -q 'Connected: yes'; then
        mark=""   # connected
    else
        mark=""   # disconnected
    fi
    printf '%s  %s\t%s\n' "$mark" "$name" "$mac"
done)

if "$SHARE" status; then share="  Stop sharing audio"; else share="  Share audio to all headsets"; fi

choice=$( {
    [ -n "$devices" ] && printf '%s\n' "$devices" | cut -f1
    printf '%s\n' "$share" "  Pair a new device…" "  Turn Bluetooth off"
} | $ROFI -p "Bluetooth")

[ -z "$choice" ] && exit 0

case "$choice" in
    *"Stop sharing audio")  "$SHARE" off ;;
    *"Share audio"*)        "$SHARE" on ;;
    *"Pair a new device"*)  blueman-manager & ;;
    *"Turn Bluetooth off")  "$SHARE" off >/dev/null 2>&1; bluetoothctl power off >/dev/null ;;
    *)
        mac=$(printf '%s\n' "$devices" | awk -F'\t' -v c="$choice" '$1 == c { print $2; exit }')
        [ -z "$mac" ] && exit 1
        if bluetoothctl info "$mac" | grep -q 'Connected: yes'; then
            bluetoothctl disconnect "$mac" >/dev/null
        else
            bluetoothctl connect "$mac" >/dev/null ||
                notify-send -a Bluetooth "Connection failed" "$(printf '%s' "$choice" | cut -c4-)"
        fi
        ;;
esac
