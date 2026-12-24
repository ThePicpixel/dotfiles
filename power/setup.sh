#!/bin/sh
# Battery tuning: TLP + deep sleep. Safe to re-run.
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"

# tuned (pulled in by the enhanced_base pattern) conflicts with tlp at the
# package level: remove it, and lock it so a dup doesn't bring it back.
if rpm -q tuned >/dev/null 2>&1; then
    sudo systemctl disable --now tuned.service 2>/dev/null || true
    sudo zypper -n rm -y tuned tuned-bash-completion tuned-zsh-completion
fi
sudo zypper -n al tuned power-profiles-daemon

sudo zypper -n in -y tlp
# TLP handles radio state itself (per TLP docs).
sudo systemctl mask systemd-rfkill.service systemd-rfkill.socket

sudo install -Dm644 "$DIR/tlp.conf" /etc/tlp.d/90-dotfiles.conf
sudo install -Dm644 "$DIR/sleep.conf" /etc/systemd/sleep.conf.d/90-dotfiles.conf

sudo systemctl enable --now tlp.service
# tlp-pd answers on the power-profiles-daemon D-Bus API, so profile
# switchers (tlpctl, waybar's power-profiles-daemon module) keep working.
sudo systemctl enable --now tlp-pd.service
sudo tlp start
