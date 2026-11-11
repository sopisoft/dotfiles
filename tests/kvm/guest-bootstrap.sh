#!/usr/bin/env bash
set -euo pipefail

repo_root=/var/lib/dotfiles-source

report_status() {
    local status=$?
    printf '\nGUEST_SETUP_EXIT=%s\n' "$status" > /dev/ttyS0
    if [[ $status -ne 0 ]]; then
        tail -n 80 /var/log/dotfiles-bootstrap.log > /dev/ttyS0 2>&1 || true
        tail -n 80 /var/log/dotfiles-verify.log > /dev/ttyS0 2>&1 || true
    fi
}
trap report_status EXIT

if [[ -r /etc/arch-release ]]; then
    pacman -Syu --noconfirm sudo git curl base-devel zsh
    usermod -aG wheel dotfiles-test
    usermod -s /bin/bash dotfiles-test
    install -Dm440 "$repo_root/tests/kvm/sudoers" /etc/sudoers.d/dotfiles-test
else
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y sudo git curl build-essential zsh
    usermod -aG sudo dotfiles-test
fi

set +o pipefail
yes '' | runuser -u dotfiles-test -- env CHEZMOI_FORCE=1 DOTFILES_KVM_TEST=1 zsh -x "$repo_root/scripts/bootstrap.zsh" 2>&1 | tee /var/log/dotfiles-bootstrap.log
bootstrap_status=${PIPESTATUS[1]}
set -o pipefail
if [[ $bootstrap_status -ne 0 ]]; then
    exit "$bootstrap_status"
fi

printf '\nBOOTSTRAP_EXIT=0\n' > /dev/ttyS0
runuser -u dotfiles-test -- bash -x "$repo_root/tests/kvm/guest-verify.sh" 2>&1 | tee /var/log/dotfiles-verify.log
verify_status=${PIPESTATUS[0]}
if [[ $verify_status -ne 0 ]]; then
    exit "$verify_status"
fi

if [[ -r /etc/arch-release ]]; then
    rm -f /tmp/start-hyprland.log
    cat "$repo_root/tests/kvm/hyprland-monitor.lua" >> /home/dotfiles-test/.config/hypr/hyprland.lua
    install -Dm644 "$repo_root/tests/kvm/getty-autologin.conf" /etc/systemd/system/getty@tty1.service.d/override.conf
    install -o dotfiles-test -g users -Dm644 "$repo_root/tests/kvm/bash-profile" /home/dotfiles-test/.bash_profile
    install -o dotfiles-test -g users -Dm644 "$repo_root/tests/kvm/bash-profile" /home/dotfiles-test/.profile
    install -Dm755 "$repo_root/tests/kvm/check-waybar.sh" /usr/local/libexec/dotfiles-kvm/check-waybar
    install -Dm644 "$repo_root/tests/kvm/check-waybar.service" /etc/systemd/system/dotfiles-kvm-check-waybar.service
    systemctl daemon-reload
    systemctl unmask --runtime dotfiles-kvm-check-waybar.service
    systemctl unmask --runtime getty@tty1.service
    systemctl daemon-reload
    systemctl enable getty@tty1.service
    systemctl enable dotfiles-kvm-check-waybar.service
    systemctl restart getty@tty1.service
    systemctl start --no-block dotfiles-kvm-check-waybar.service
else
    trap - EXIT
    printf '\nGUEST_SETUP_EXIT=0\n' > /dev/ttyS0
    poweroff
fi
