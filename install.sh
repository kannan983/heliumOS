#!/usr/bin/env bash
# HeliumOS installer for Fedora 44 (Workstation or KDE): Hyprland + Noctalia + the HeliumOS
# Quickshell bar, lock screen, modes and scripts. Run as your user (it asks for sudo).
#   ./install.sh          install packages + configs
#   ./install.sh --sddm   also install the HeliumOS SDDM login theme (KDE spin / SDDM only)
# Existing configs are moved to ~/.local/share/helium/backup-<date>/ first.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
with_sddm=0
for a in "$@"; do
    case "$a" in
        --sddm) with_sddm=1 ;;
        -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
        *) echo "unknown option: $a" >&2; exit 1 ;;
    esac
done

say() { printf '\n\033[1;33m==> %s\033[0m\n' "$*"; }

[ "$(id -u)" -ne 0 ] || { echo "Run as your normal user, not root." >&2; exit 1; }
. /etc/os-release
[ "${ID:-}" = fedora ] || { echo "HeliumOS is made for Fedora (found: ${ID:-unknown})." >&2; exit 1; }
[ "${VERSION_ID:-0}" -ge 44 ] || echo "Warning: tested on Fedora 44, you have ${VERSION_ID:-?}."

say "Enabling COPR repositories (Hyprland, Quickshell, Ghostty)"
sudo dnf install -y dnf5-plugins
sudo dnf copr enable -y lionheartp/Hyprland
sudo dnf copr enable -y errornointernet/quickshell
sudo dnf copr enable -y scottames/ghostty
# Noctalia, Quickshell and their Wayland libraries come from Fedora / their own COPR, not this one
sudo dnf config-manager setopt "copr:copr.fedorainfracloud.org:lionheartp:Hyprland.excludepkgs=noctalia*,kitty*,quickshell*,wlroots*,wayland-protocols*"

say "Installing packages"
sudo dnf install -y \
    hyprland xdg-desktop-portal-hyprland hyprpolkitagent hyprland-guiutils hyprsunset hyprpicker \
    noctalia quickshell ghostty \
    brightnessctl btop cava jetbrains-mono-fonts \
    grim slurp wl-clipboard jq socat qrencode ImageMagick ffmpeg-free libnotify \
    dolphin kdialog breeze-icon-theme pam-kwallet python3 curl ripgrep fd-find pulseaudio-utils

if ! command -v satty >/dev/null; then
    say "Installing Satty (screenshot editor) from its GitHub release"
    tmp="$(mktemp -d)"
    curl -fsSL -o "$tmp/satty.tgz" https://github.com/gabm/Satty/releases/latest/download/satty-x86_64-unknown-linux-gnu.tar.gz
    tar -xzf "$tmp/satty.tgz" -C "$tmp"
    install -Dm755 "$(find "$tmp" -type f -name satty | head -1)" "$HOME/.local/bin/satty"
    rm -rf "$tmp"
fi

say "Installing configs"
backup="$HOME/.local/share/helium/backup-$(date +%F-%H%M%S)"
put() {   # put <source in repo> <target>: back up what's there, then copy
    local src="$here/$1" dst="$2"
    if [ -e "$dst" ]; then
        mkdir -p "$backup/$(dirname "${dst#$HOME/}")"
        mv "$dst" "$backup/${dst#$HOME/}"
    fi
    mkdir -p "$(dirname "$dst")"
    cp -a "$src" "$dst"
}
put config/hypr/hyprland.lua                  "$HOME/.config/hypr/hyprland.lua"
put config/quickshell/helium                  "$HOME/.config/quickshell/helium"
put config/noctalia                           "$HOME/.config/noctalia"
put config/ghostty/config                     "$HOME/.config/ghostty/config"
put config/btop/btop.conf                     "$HOME/.config/btop/btop.conf"
put config/fontconfig/conf.d/50-helium-monospace.conf "$HOME/.config/fontconfig/conf.d/50-helium-monospace.conf"
put config/xdg-desktop-portal/hyprland-portals.conf   "$HOME/.config/xdg-desktop-portal/hyprland-portals.conf"
put config/systemd/user/hyprland-session.target       "$HOME/.config/systemd/user/hyprland-session.target"
put config/systemd/user/helium-lock-sleep.service     "$HOME/.config/systemd/user/helium-lock-sleep.service"
for p in "$here"/plugins/*/; do
    put "plugins/$(basename "$p")" "$HOME/.local/share/noctalia/plugins/$(basename "$p")"
done
put assets/voice-2.svg "$HOME/.local/share/helium/voice-2.svg"
mkdir -p "$HOME/.local/bin" "$HOME/.config/helium" "$HOME/.local/state/helium" "$HOME/Pictures/Wallpapers/mine"
for f in "$here"/bin/*; do put "bin/$(basename "$f")" "$HOME/.local/bin/$(basename "$f")"; done
chmod +x "$HOME"/.local/bin/helium-*

systemctl --user daemon-reload
systemctl --user enable helium-lock-sleep.service

if [ "$with_sddm" = 1 ]; then
    say "Installing the HeliumOS SDDM theme"
    sudo cp -r "$here/sddm/helium" /usr/share/sddm/themes/helium
    printf '[Theme]\nCurrent=helium\n' | sudo tee /etc/sddm.conf.d/helium-theme.conf >/dev/null
fi

say "Done"
[ -d "$backup" ] && echo "Your previous configs: $backup"
cat <<'EOF'
Log out and pick "Hyprland" on the login screen.
  Super+K     all keybindings
  Super+Space launcher
  Super+F1/F2/F3  Office / DevOps / Hacking modes
Make it yours: ~/.config/hypr/hyprland.lua (monitors at the top), weather city in
~/.config/noctalia/config.toml ([location] address).
EOF
