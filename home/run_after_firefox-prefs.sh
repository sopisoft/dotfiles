#!/usr/bin/env bash
set -euo pipefail

profiles_file="$HOME/.mozilla/firefox/profiles.ini"
mkdir -p "$(dirname -- "$profiles_file")"

if [[ ! -r "$profiles_file" ]]; then
    if [[ "${DOTFILES_KVM_TEST:-0}" == 1 ]]; then
        mkdir -p "$HOME/.mozilla/firefox/dotfiles"
        cat > "$profiles_file" <<'EOF'
[Profile0]
Name=dotfiles
IsRelative=1
Path=dotfiles
Default=1

[General]
StartWithLastProfile=1
Version=2
EOF
    else
        firefox_command="$(command -v firefox || command -v firefox-esr)"
        "$firefox_command" --headless --CreateProfile dotfiles
    fi
fi

profile_path="$(awk -F= '
    /^\[Profile[0-9]+\]$/ { in_profile=1; next }
    /^\[/ { in_profile=0 }
    in_profile && $1 == "Path" { path=substr($0, index($0, "=") + 1) }
    in_profile && $1 == "Default" && $2 == "1" { default_path=path }
    END { if (default_path != "") print default_path; else print path }
' "$profiles_file")"

if [[ "$profile_path" != /* ]]; then
    profile_path="$HOME/.mozilla/firefox/$profile_path"
fi
install -Dm644 "$HOME/.config/firefox/user.js" "$profile_path/user.js"
