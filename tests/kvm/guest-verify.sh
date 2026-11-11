#!/usr/bin/env bash
set -euo pipefail

test -f "$HOME/.config/zsh/01-completion.zsh"
test -f "$HOME/.config/waybar/config.jsonc"
test -f "$HOME/.config/greetd/config.toml"
test -f "$HOME/.config/greetd/regreet.toml"
test -f "$HOME/.config/greetd/regreet.css"
test -r "$HOME/.config/alacritty/alacritty.toml"
grep -Fq '"persistent-workspaces": {"*": 10}' "$HOME/.config/waybar/config.jsonc"
grep -Fq '"format-icons": {"active": "●", "empty": "·", "visible": "●", "default": "●"}' "$HOME/.config/waybar/config.jsonc"
grep -Fq '"format": " {:%Y/%m/%d %H:%M}"' "$HOME/.config/waybar/config.jsonc"
test -f "$HOME/.config/Code/User/settings.json"
grep -Fq 'editor.fontSize": 15' "$HOME/.config/Code/User/settings.json"
grep -Fq 'font_family family="UDEV Gothic"' "$HOME/.config/kitty/kitty.conf"
test -r "$HOME/.local/share/zinit/zinit.git/zinit.zsh"
command -v kitty >/dev/null
command -v rofi >/dev/null
command -v btop >/dev/null
command -v nm-applet >/dev/null
command -v nm-connection-editor >/dev/null
command -v nwg-displays >/dev/null
command -v nwg-look >/dev/null
command -v pavucontrol >/dev/null
command -v boltctl >/dev/null
command -v bluetoothctl >/dev/null
command -v blueman-applet >/dev/null
command -v blueman-manager >/dev/null
command -v wpctl >/dev/null
command -v thunar >/dev/null
command -v zathura >/dev/null
command -v xarchiver >/dev/null
test -r "$HOME/.config/hypr/hypridle.conf"
command -v code >/dev/null
fc-match 'UDEV Gothic' | grep -q 'UDEV Gothic'
fc-match sans-serif | grep -q 'UDEV Gothic'
test -r "$HOME/.config/fontconfig/conf.d/60-udev-gothic.conf"
test -r "$HOME/.local/share/applications/kitty.desktop"
test -r "$HOME/.local/share/applications/windows-vm.desktop"
test -x "$HOME/.local/bin/windows-vm-launcher"
test -r "$HOME/.local/share/icons/windows-vm.svg"
test -r "$HOME/.local/share/backgrounds/hyprland.png"
test -r "$HOME/.config/firefox/user.js"

if [[ -r /etc/arch-release ]]; then
    pacman -Q bolt bluez bluez-utils blueman cage otf-font-awesome greetd greetd-regreet gvfs thunar thunar-archive-plugin tumbler xarchiver zathura zathura-pdf-mupdf hyprland hypridle hyprlock hyprpolkitagent mako waybar swaybg kitty rofi btop networkmanager network-manager-applet nm-connection-editor nwg-displays pavucontrol pipewire-audio polkit libnotify code firefox xdg-desktop-portal-gtk xdg-desktop-portal-hyprland karukan-git ttf-udev-gothic
    test -r /etc/greetd/config.toml
    test -r /etc/greetd/regreet.toml
    test -r /etc/greetd/regreet.css
    command -v cage >/dev/null
    command -v regreet >/dev/null
    test -x "$HOME/.local/bin/screenshot"
    test -x "$HOME/.local/bin/network-applet"
    command -v notify-send >/dev/null
    test -r /usr/share/fonts/TTF/UDEVGothic-Regular.ttf
    test -r "$HOME/.config/hypr/hyprlock.conf"
    test -r "$HOME/.config/mako/config"
else
    command -v firefox-esr >/dev/null
    test -r "$HOME/.local/share/fonts/udev-gothic/UDEVGothic-Regular.ttf"
    test -r /usr/local/share/fonts/udev-gothic/UDEVGothic-Regular.ttf
fi
