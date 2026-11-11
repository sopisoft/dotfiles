#!/bin/sh
set -eu

font_source="$HOME/.local/share/fonts/udev-gothic"
font_target=/usr/local/share/fonts/udev-gothic

if [ ! -d "$font_source" ]; then
    exit 0
fi

sudo install -d "$font_target"
for font in "$font_source"/*.ttf; do
    [ -f "$font" ] || continue
    sudo install -m644 "$font" "$font_target/$(basename "$font")"
done
sudo fc-cache -f "$font_target"
