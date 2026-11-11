#!/bin/sh
set -eu

if [ ! -x /usr/bin/regreet ]; then
    exit 0
fi

sudo install -Dm644 "$HOME/.config/greetd/config.toml" /etc/greetd/config.toml
sudo install -Dm644 "$HOME/.config/greetd/regreet.toml" /etc/greetd/regreet.toml
sudo install -Dm644 "$HOME/.config/greetd/regreet.css" /etc/greetd/regreet.css
sudo install -Dm644 "$HOME/.local/share/backgrounds/hyprland.png" /usr/share/backgrounds/dotfiles/hyprland.png

if [ "${DOTFILES_KVM_TEST:-0}" = 1 ] || systemctl is-enabled display-manager.service >/dev/null 2>&1; then
    exit 0
fi

sudo systemctl enable --now greetd.service
