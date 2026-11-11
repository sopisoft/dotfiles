#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/dotfiles-kvm"
result_dir="$cache_dir/results"
memory="${QEMU_MEMORY:-6G}"
cpus="${QEMU_CPUS:-4}"
disk_size="${QEMU_DISK_SIZE:-40G}"
clean=0

case "${1:-}" in
    "") ;;
    --clean) clean=1 ;;
    *) echo "usage: $0 [--clean]" >&2; exit 2 ;;
esac

for command_name in qemu-system-x86_64 qemu-img cloud-localds curl tar base64 fold sed seq timeout socat; do
    if ! command -v "$command_name" >/dev/null 2>&1; then
        echo "missing prerequisite: $command_name" >&2
        exit 1
    fi
done

if [[ ! -r /dev/kvm || ! -w /dev/kvm ]]; then
    echo "KVM is unavailable; enable virtualization and grant access to /dev/kvm" >&2
    exit 1
fi

mkdir -p "$cache_dir" "$result_dir"
if [[ "$clean" == 1 ]]; then
    rm -f "$cache_dir/arch-cloudimg.qcow2" "$cache_dir/debian-13-genericcloud-amd64.qcow2"
fi
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

repo_archive="$work_dir/dotfiles.tar.gz"
tar -czf "$repo_archive" --exclude=.git --exclude=target --exclude=result -C "$repo_root" .

save_screenshot() {
    local monitor_socket="$1"
    local screenshot="$2"
    local png="$3"

    printf 'screendump %s\n' "$screenshot" | socat - "UNIX-CONNECT:$monitor_socket" >/dev/null 2>&1 || true
    [[ -s "$screenshot" ]] || return 1
    if command -v ffmpeg >/dev/null 2>&1 && ffmpeg -hide_banner -loglevel error -y -i "$screenshot" "$png"; then
        printf '%s\n' "$png"
    else
        printf '%s\n' "$screenshot"
    fi
}

fail_visual_check() {
    local distro="$1"
    local qemu_pid="$2"
    local monitor_socket="$3"
    local serial_log="$4"
    local screenshot="$5"
    local overlay="$6"
    local message="$7"
    local captured

    tail -n 60 "$serial_log" >&2
    captured="$(save_screenshot "$monitor_socket" "$screenshot" "$result_dir/$distro.png" || true)"
    [[ -z "$captured" ]] || echo "QEMU screenshot: $captured" >&2
    kill "$qemu_pid" 2>/dev/null || true
    rm -f "$overlay"
    echo "$message" >&2
    return 1
}

run_vm() {
    local distro="$1"
    local image_url="$2"
    local image_name="$3"
    local visual="$4"
    local base_image="$cache_dir/$image_name"
    local overlay="$work_dir/$distro.qcow2"
    local seed="$work_dir/$distro-seed.img"
    local user_data="$work_dir/$distro-user-data"
    local serial_log="$work_dir/$distro-serial.log"
    local monitor_socket="$work_dir/$distro-monitor.sock"
    local screenshot="$result_dir/$distro.ppm"

    if [[ ! -s "$base_image" ]]; then
        echo "Downloading $distro cloud image"
        curl -fL "$image_url" -o "$base_image.part"
        mv "$base_image.part" "$base_image"
    fi

    archive_data="$work_dir/$distro-archive-data"
    base64 -w0 "$repo_archive" | fold -w 76 | sed 's/^/      /' > "$archive_data"
    printf '\n' >> "$archive_data"
    sed -e "/^__DOTFILES_ARCHIVE__$/r $archive_data" \
        -e '/^__DOTFILES_ARCHIVE__$/d' \
        "$repo_root/tests/kvm/user-data.yaml" > "$user_data"

    local instance_id="dotfiles-$distro-$(date -u +%Y%m%dT%H%M%S)-$$"
    printf 'instance-id: %s\nlocal-hostname: dotfiles-%s\n' "$instance_id" "$distro" > "$work_dir/$distro-meta-data"
    cloud-localds "$seed" "$user_data" "$work_dir/$distro-meta-data"
    qemu-img create -q -f qcow2 -F qcow2 -b "$base_image" "$overlay"
    qemu-img resize "$overlay" "$disk_size" >/dev/null

    local -a qemu_args=(
        -machine accel=kvm
        -cpu host -smp "$cpus" -m "$memory"
        -global isa-fdc.fdtypeA=none -global isa-fdc.fdtypeB=none
        -drive "file=$overlay,if=virtio,format=qcow2"
        -drive "file=$seed,media=cdrom,readonly=on"
        -netdev user,id=net0 -device virtio-net-pci,netdev=net0
        -monitor "unix:$monitor_socket,server=on,wait=off"
        -serial "file:$serial_log" -no-reboot
    )

    if [[ "$visual" == yes ]]; then
        qemu_args+=(-device virtio-vga,xres=1280,yres=720 -display gtk,gl=off)
    else
        qemu_args+=(-display none)
    fi

    echo "Testing $distro in QEMU/KVM"
    timeout --foreground 90m qemu-system-x86_64 "${qemu_args[@]}" &
    local qemu_pid=$!

    local attempt
    local startup_attempts=5400
    for attempt in $(seq 1 "$startup_attempts"); do
        grep -q '^GUEST_SETUP_EXIT=' "$serial_log" 2>/dev/null && break
        if ! kill -0 "$qemu_pid" 2>/dev/null; then
            tail -n 60 "$serial_log" >&2 || true
            rm -f "$overlay"
            echo "$distro VM exited before bootstrap finished" >&2
            return 1
        fi
        sleep 1
    done

    if ! grep -q '^GUEST_SETUP_EXIT=0' "$serial_log"; then
        tail -n 60 "$serial_log" >&2 || true
        echo "$distro bootstrap failed or timed out" >&2
        kill "$qemu_pid" 2>/dev/null || true
        rm -f "$overlay"
        return 1
    fi

    if [[ "$visual" == yes ]]; then
        echo "Waiting for Waybar in the Hyprland session"
        for attempt in $(seq 1 180); do
            if grep -q '^DISPLAY_OUTPUTS=[1-9]' "$serial_log" && grep -q '^WAYBAR_RUNNING=1' "$serial_log"; then
                break
            fi
            if grep -q '^DISPLAY_OUTPUTS=0' "$serial_log" || grep -q '^WAYBAR_RUNNING=0' "$serial_log"; then
                fail_visual_check "$distro" "$qemu_pid" "$monitor_socket" "$serial_log" \
                    "$screenshot" "$overlay" \
                    "Hyprland has no active display output or Waybar did not start"
            fi
            sleep 1
        done
        if ! grep -q '^WAYBAR_RUNNING=1' "$serial_log"; then
            fail_visual_check "$distro" "$qemu_pid" "$monitor_socket" "$serial_log" \
                "$screenshot" "$overlay" \
                "Timed out waiting for an active display output and Waybar"
        fi

        sleep 5
        if ! screenshot="$(save_screenshot "$monitor_socket" "$screenshot" "$result_dir/$distro.png")"; then
            kill "$qemu_pid" 2>/dev/null || true
            rm -f "$overlay"
            echo "QEMU did not create the Waybar screenshot" >&2
            return 1
        fi
        printf 'quit\n' | socat - "UNIX-CONNECT:$monitor_socket" >/dev/null
    fi

    wait "$qemu_pid"
    rm -f "$overlay"
    echo "$distro: PASS"
    if [[ "$visual" == yes ]]; then
        echo "Waybar screenshot: $screenshot"
    fi
}

run_vm arch \
    https://geo.mirror.pkgbuild.com/images/latest/Arch-Linux-x86_64-cloudimg.qcow2 \
    arch-cloudimg.qcow2 yes
run_vm debian \
    https://cloud.debian.org/images/cloud/trixie/latest/debian-13-genericcloud-amd64.qcow2 \
    debian-13-genericcloud-amd64.qcow2 no
echo "Arch and Debian bootstrap tests passed"
