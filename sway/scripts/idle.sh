#!/bin/sh
# Idle handling: dim -> lock -> screen off, and suspend on battery only.
LOCK="$HOME/.config/sway/scripts/lock.sh -f"
ON_BAT='[ "$(cat /sys/class/power_supply/AC/online)" = 0 ]'

exec swayidle -w \
    timeout 180 'brightnessctl -d intel_backlight -s set 10%' \
        resume 'brightnessctl -d intel_backlight -r' \
    timeout 300 "$LOCK" \
    timeout 330 'swaymsg "output * power off"' \
        resume 'swaymsg "output * power on"' \
    timeout 900 "$ON_BAT && systemctl suspend" \
    before-sleep "$LOCK" \
    lock "$LOCK"
