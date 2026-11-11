#!/usr/bin/env bash
set -euo pipefail

uid=$(id -u dotfiles-test)
runtime_dir="/run/user/$uid"
monitor_name=unknown
monitor_resolution=unknown
output_count=0
signature=""
waybar_running=0

hyprctl_for_session() {
    local signature="$1"
    shift
    runuser -u dotfiles-test -- env \
        XDG_RUNTIME_DIR="$runtime_dir" \
        HYPRLAND_INSTANCE_SIGNATURE="$signature" \
        hyprctl "$@"
}

for attempt in {1..60}; do
    socket_path=$(find "$runtime_dir/hypr" -maxdepth 2 -type s -name .socket.sock -print -quit 2>/dev/null || true)
    if [[ -n "$socket_path" ]]; then
        signature="${socket_path%/.socket.sock}"
        signature="${signature##*/}"
        monitors=$(hyprctl_for_session "$signature" -j monitors 2>/dev/null || echo '[]')
        layers=$(hyprctl_for_session "$signature" layers 2>/dev/null || true)
        monitor_name=$(jq -r '.[0].name // empty' <<< "$monitors")
        if [[ -n "$monitor_name" ]]; then
            output_count=$(jq '[.[] | select(.width > 0 and .height > 0)] | length' <<< "$monitors")
            monitor_resolution=$(jq -r '.[0] | "\(.width)x\(.height)"' <<< "$monitors")
            if [[ "$output_count" =~ ^[1-9][0-9]*$ && "$monitor_resolution" == 1280x720 ]] && \
                pgrep -u "$uid" -x waybar >/dev/null && grep -Fq 'namespace: waybar' <<< "$layers"; then
                waybar_running=1
                break
            fi
        fi
    fi
    sleep 2
done

if [[ "$waybar_running" == 0 ]]; then
    printf '\nDISPLAY_OUTPUTS=%s\nDISPLAY_MODE=%s\nWAYBAR_RUNNING=0\n' \
        "$output_count" "$monitor_resolution" > /dev/ttyS0
    printf 'MONITOR_NAME=%s\n' "$monitor_name" > /dev/ttyS0
    journalctl -b -u getty@tty1.service --no-pager -n 40 > /dev/ttyS0 2>&1 || true
    ps -u dotfiles-test -o pid,ppid,comm,args > /dev/ttyS0 2>&1 || true
    [[ ! -r /tmp/start-hyprland.log ]] || cat /tmp/start-hyprland.log > /dev/ttyS0
    [[ ! -r /home/dotfiles-test/.cache/waybar.log ]] || tail -n 60 /home/dotfiles-test/.cache/waybar.log > /dev/ttyS0
    exit 1
fi

jq -e '."modules-right" == ["network", "battery", "backlight", "pulseaudio", "cpu", "memory", "clock", "tray"]' \
    /home/dotfiles-test/.config/waybar/config.jsonc >/dev/null
printf '\nDISPLAY_OUTPUTS=%s\nDISPLAY_MODE=%s\nWAYBAR_RUNNING=1\nBAR_CONTROLS=network,battery,backlight,pulseaudio\n' \
    "$output_count" "$monitor_resolution" > /dev/ttyS0
