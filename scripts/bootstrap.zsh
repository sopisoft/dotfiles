#!/usr/bin/env zsh
set -euo pipefail

repo_root="${0:A:h:h}"

install_aur_package() {
    local package="$1"
    local build_dir
    build_dir="$(mktemp -d)"

    if ! git clone --depth 1 "https://aur.archlinux.org/$package.git" "$build_dir/$package"; then
        rm -rf -- "$build_dir"
        return 1
    fi
    if ! (cd "$build_dir/$package" && makepkg -si); then
        rm -rf -- "$build_dir"
        return 1
    fi

    rm -rf -- "$build_dir"
}

if ! command -v sudo >/dev/null 2>&1; then
    echo "missing prerequisite: sudo" >&2
    exit 1
fi

if [[ -r /etc/arch-release ]]; then
    package_file="$repo_root/packages/arch/packages.txt"
    packages=("${(@f)$(<"$package_file")}")
    sudo pacman -Syu --needed "${packages[@]}"
    for package in karukan-git ttf-udev-gothic; do
        if ! pacman -Q "$package" >/dev/null 2>&1; then
            install_aur_package "$package"
        fi
    done
else
    if [[ ! -r /etc/os-release ]]; then
        echo "cannot identify this Linux distribution (/etc/os-release is missing)" >&2
        exit 1
    fi

    . /etc/os-release
    distro_id="${ID:-}"
    if [[ ! -r "$repo_root/packages/$distro_id/packages.txt" ]]; then
        distro_id=""
        id_like="${ID_LIKE:-}"
        for compatible_id in ${(z)id_like}; do
            if [[ -r "$repo_root/packages/$compatible_id/packages.txt" ]]; then
                distro_id="$compatible_id"
                break
            fi
        done
    fi
    if [[ -z "$distro_id" ]]; then
        echo "no package list for this distribution: ${ID:-unknown}" >&2
        exit 1
    fi

    package_file="$repo_root/packages/$distro_id/packages.txt"
    if [[ ! -r /etc/apt/sources.list.d/vscode.sources ]]; then
        curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | sudo tee /usr/share/keyrings/microsoft.asc >/dev/null
        printf 'Types: deb\nURIs: https://packages.microsoft.com/repos/code\nSuites: stable\nComponents: main\nArchitectures: amd64,arm64,armhf\nSigned-By: /usr/share/keyrings/microsoft.asc\n' \
            | sudo tee /etc/apt/sources.list.d/vscode.sources >/dev/null
    fi
    if ! command -v pacapt >/dev/null 2>&1; then
        if ! command -v curl >/dev/null 2>&1; then
            echo "missing prerequisite: curl (required to install pacapt)" >&2
            exit 1
        fi
        pacapt_tmp="$(mktemp)"
        trap 'rm -f -- "$pacapt_tmp"' EXIT
        curl -fsSL https://github.com/icy/pacapt/raw/ng/pacapt -o "$pacapt_tmp"
        sudo install -Dm755 "$pacapt_tmp" /usr/local/bin/pacapt
    fi

    packages=("${(@f)$(<"$package_file")}")
    sudo env DEBIAN_FRONTEND=noninteractive pacapt -Sy
    sudo env DEBIAN_FRONTEND=noninteractive pacapt -S "${packages[@]}"
fi

if ! command -v pixi >/dev/null 2>&1; then
    curl -fsSL https://pixi.sh/install.sh | PIXI_NO_PATH_UPDATE=1 bash
fi

if ! command -v chezmoi >/dev/null 2>&1; then
    mkdir -p "$HOME/.local/bin"
    curl -fsSL https://get.chezmoi.io | sh -s -- -b "$HOME/.local/bin"
    PATH="$HOME/.local/bin:$PATH"
fi

zinit_dir="${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git"
if [[ ! -r "$zinit_dir/zinit.zsh" ]]; then
    mkdir -p "$(dirname -- "$zinit_dir")"
    rm -rf -- "$zinit_dir"
    git clone --depth 1 https://github.com/zdharma-continuum/zinit.git "$zinit_dir"
fi

chezmoi_args=(--source "$repo_root" apply)
if [[ "${DOTFILES_KVM_TEST:-0}" == 1 ]]; then
    chezmoi_args+=(--verbose --keep-going)
fi
if [[ "${CHEZMOI_FORCE:-0}" == 1 ]]; then
    chezmoi_args+=(--force)
fi
chezmoi "${chezmoi_args[@]}"
