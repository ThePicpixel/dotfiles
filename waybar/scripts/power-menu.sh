#!/bin/sh
# Waybar power menu: lock / logout / reboot / shutdown via rofi.
# Destructive actions ask for confirmation.

ROFI="rofi -dmenu -i -theme rounded-nord-dark"

confirm() {
    [ "$(printf 'No\nYes\n' | $ROFI -p "$1?")" = "Yes" ]
}

choice=$(printf '  Lock\n  Logout\n  Reboot\n  Shutdown\n' | $ROFI -p "Power")

case "$choice" in
    *Lock)     ~/.config/sway/scripts/lock.sh ;;
    *Logout)   confirm "Logout"   && swaymsg exit ;;
    *Reboot)   confirm "Reboot"   && systemctl reboot ;;
    *Shutdown) confirm "Shutdown" && systemctl poweroff ;;
esac
