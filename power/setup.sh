#!/bin/sh
# Battery tuning: TLP + deep sleep. Safe to re-run.
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"

sudo zypper -n in -y tlp

# TLP replaces these; running them side by side makes them fight.
for svc in tuned power-profiles-daemon; do
    if systemctl list-unit-files "$svc.service" >/dev/null 2>&1; then
        sudo systemctl disable --now "$svc.service" 2>/dev/null || true
    fi
done
# TLP handles radio state itself (per TLP docs).
sudo systemctl mask systemd-rfkill.service systemd-rfkill.socket

sudo install -Dm644 "$DIR/tlp.conf" /etc/tlp.d/90-dotfiles.conf
sudo install -Dm644 "$DIR/sleep.conf" /etc/systemd/sleep.conf.d/90-dotfiles.conf

sudo systemctl enable --now tlp.service
sudo tlp start
