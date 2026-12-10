#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES="$(cd -- "$SCRIPT_DIR/../.." && pwd)"
CONFIG_HOME="$HOME/.config"
BACKUP_SUFFIX=".dotfiles-backup.$(date +%Y%m%d%H%M%S)"

link_config() {
    local source="$1"
    local target="$2"
    local backup

    mkdir -p -- "$(dirname -- "$target")"

    if [ -L "$target" ] && [ "$(readlink -- "$target")" = "$source" ]; then
        printf 'Already linked: %s\n' "$target"
        return
    fi

    if [ -e "$target" ] || [ -L "$target" ]; then
        backup="${target}${BACKUP_SUFFIX}"
        local suffix=1
        while [ -e "$backup" ] || [ -L "$backup" ]; do
            backup="${target}${BACKUP_SUFFIX}.${suffix}"
            suffix=$((suffix + 1))
        done
        mv -- "$target" "$backup"
        printf 'Backed up existing file: %s\n' "$backup"
    fi

    ln -s -- "$source" "$target"
    printf 'Linked: %s -> %s\n' "$target" "$source"
}

# Keep Fedora's packaged ~/.config/sway/config so its config.d layering and
# system startup snippets (including Waybar and swayidle) remain active.
link_config "$SCRIPT_DIR/sway/config.fedora" "$CONFIG_HOME/sway/config.d/99-dotfiles.conf"
link_config "$SCRIPT_DIR/sway/definitions.fedora" "$CONFIG_HOME/sway/definitions.fedora"
link_config "$SCRIPT_DIR/sway/keybinds.fedora" "$CONFIG_HOME/sway/keybinds.fedora"
link_config "$SCRIPT_DIR/sway/windowrules.fedora" "$CONFIG_HOME/sway/windowrules.fedora"

# Fedora's Waybar autostart uses the standard config/style locations.
link_config "$SCRIPT_DIR/waybar/waybar_sway.fedora" "$CONFIG_HOME/waybar/config"
link_config "$SCRIPT_DIR/waybar/style.css" "$CONFIG_HOME/waybar/style.css"
link_config "$SCRIPT_DIR/wofi/style.css" "$CONFIG_HOME/wofi/style.css"
link_config "$SCRIPT_DIR/dunst/dunstrc" "$CONFIG_HOME/dunst/dunstrc"
link_config "$SCRIPT_DIR/kanshi/config" "$CONFIG_HOME/kanshi/config"

# Keep runtime wallpaper state in ~/.config/scripts while linking only the
# Fedora variants this Sway profile invokes.
link_config "$DOTFILES/tools/scripts/idle.fedora" "$CONFIG_HOME/scripts/idle.fedora"
link_config "$DOTFILES/tools/scripts/powermenu.fedora" "$CONFIG_HOME/scripts/powermenu.fedora"
link_config "$DOTFILES/tools/scripts/random_wallpaper.fedora" "$CONFIG_HOME/scripts/random_wallpaper.fedora"

cat <<'EOF'

Fedora Sway user configuration linked.
Review ~/.config/kanshi/config for your connected display names.
Install any missing packages from tools/wayland/fedora-packages.txt using
rpm-ostree, then reboot into the new deployment. This script does not install
packages or replace Fedora's main Sway configuration.
EOF

if [ -e "$CONFIG_HOME/sway/config" ] || [ -L "$CONFIG_HOME/sway/config" ]; then
    printf '\nWarning: %s already exists and was left untouched.\n' "$CONFIG_HOME/sway/config"
    printf 'Check that it still loads Fedora config.d snippets; otherwise Waybar and swayidle defaults may not start.\n'
fi
