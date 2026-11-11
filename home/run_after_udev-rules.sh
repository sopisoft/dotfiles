#!/bin/sh
set -eu

rule="$HOME/.config/udev/rules.d/70-dotfiles-serial-access.rules"
target=/etc/udev/rules.d/70-dotfiles-serial-access.rules

if [ "${DOTFILES_KVM_TEST:-0}" = 1 ]; then
    exit 0
fi

if ! cmp -s "$rule" "$target"; then
    sudo install -Dm644 "$rule" "$target"
    sudo udevadm control --reload-rules
    sudo udevadm trigger --subsystem-match=tty
fi
