#!/bin/sh
set -eu

if systemctl is-active --quiet systemd-networkd.service; then
    echo "systemd-networkd is active; NetworkManager was installed but not started" >&2
    exit 0
fi

sudo systemctl enable --now NetworkManager.service
