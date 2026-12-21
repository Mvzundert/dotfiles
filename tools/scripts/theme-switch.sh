#!/usr/bin/env bash
set -euo pipefail

KITTY_DIR="$HOME/.config/kitty"
NVIM_DIR="$HOME/.config/nvim"
DOOM_CONFIG_DIR="$HOME/.config/doom"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
TMUX_THEME_DIR="$(cd -- "$SCRIPT_DIR/../multiplex/tmux/config/themes" && pwd)"

# -------------------------------------------------------------------
# Helpers
# -------------------------------------------------------------------
usage() {
    echo "Usage: theme-switch.sh <theme>"
    echo "  themes: gruvbox | doom-one | tokyonight | everforest"
    exit 1
}

# -------------------------------------------------------------------
# Parse argument
# -------------------------------------------------------------------
THEME="${1:-}"
if [[ ! "$THEME" =~ ^(gruvbox|doom-one|tokyonight|everforest)$ ]]; then
    usage
fi

echo "==> Switching supported configs to $THEME …"

# -------------------------------------------------------------------
# Kitty — terminal emulator
# -------------------------------------------------------------------
kitty_switch() {
    if [[ ! -d "$KITTY_DIR" ]]; then
        echo "   kitty: config dir not found, skipping"
        return
    fi

    local kitty_theme="$1"
    case "$1" in
        gruvbox) kitty_theme="gruvbox-dark" ;;
        everforest) kitty_theme="everforest" ;;
    esac
    local theme_file="$KITTY_DIR/$kitty_theme.conf"
    local current="$KITTY_DIR/current-theme.conf"

    if [[ ! -f "$theme_file" ]]; then
        echo "   kitty: WARNING — $theme_file not found, skipping"
        return
    fi

    cp "$theme_file" "$current"
    echo "   kitty: current-theme.conf -> $1"

    if command -v kitty &>/dev/null && kitty @ ls &>/dev/null 2>&1; then
        kitty @ set-colors --all -c "$current" 2>/dev/null || true
        echo "   kitty: hot-reloaded all windows"
    fi
}

# -------------------------------------------------------------------
# Tmux — terminal multiplexer
# -------------------------------------------------------------------
tmux_switch() {
    local tmux_theme
    case "$1" in
        everforest|tokyonight) tmux_theme="$1" ;;
        *)
            echo "   tmux: no $1 theme mapping, leaving unchanged"
            return
            ;;
    esac

    local theme_file="$TMUX_THEME_DIR/$tmux_theme.conf"
    local current="$TMUX_THEME_DIR/current-theme.conf"
    if [[ ! -f "$theme_file" ]]; then
        echo "   tmux: WARNING — $theme_file not found, skipping"
        return
    fi

    cp "$theme_file" "$current"
    echo "   tmux: current-theme.conf -> $tmux_theme"

    if command -v tmux &>/dev/null && tmux display-message -p '#S' &>/dev/null; then
        tmux source-file "$current" 2>/dev/null || true
        echo "   tmux: theme reloaded"
    fi
}

# -------------------------------------------------------------------
# Neovim — editor
# -------------------------------------------------------------------
nvim_switch() {
    local theme_file="$NVIM_DIR/current-theme.lua"
    if [[ ! -d "$NVIM_DIR" ]]; then
        echo "   nvim: config dir not found, skipping"
        return
    fi

    local nvim_colorscheme

    case "$1" in
        gruvbox)   nvim_colorscheme="gruvbox" ;;
        doom-one)  nvim_colorscheme="doom-one" ;;
        tokyonight) nvim_colorscheme="tokyonight" ;;
        everforest) nvim_colorscheme="everforest" ;;
    esac

    echo "vim.cmd.colorscheme '$nvim_colorscheme'" > "$theme_file"
    echo "   nvim: current-theme.lua -> $nvim_colorscheme"

    if command -v nvim &>/dev/null; then
        for server in $(nvim --serverlist 2>/dev/null || true); do
            nvim --server "$server" --remote-expr "vim.cmd.colorscheme('$nvim_colorscheme')" 2>/dev/null || true
        done
    fi
}

# -------------------------------------------------------------------
# Bat — syntax highlighter
# -------------------------------------------------------------------
bat_switch() {
    if [[ "$1" == "everforest" ]]; then
        echo "   bat: no Everforest mapping, leaving unchanged"
        return
    fi

    local bat_theme
    case "$1" in
        gruvbox)   bat_theme="gruvbox" ;;
        doom-one)  bat_theme="Dracula" ;;
        tokyonight) bat_theme="Dracula" ;;
    esac

    local fish_conf_dir="${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d"
    if [[ ! -d "$fish_conf_dir" ]]; then
        echo "   bat: fish conf.d not found, skipping"
        return
    fi

    printf 'set -gx BAT_THEME "%s"\n' "$bat_theme" > "$fish_conf_dir/theme_bat.fish"
    echo "   bat: theme -> $bat_theme (via BAT_THEME env var)"
}

# -------------------------------------------------------------------
# Doom Emacs
# -------------------------------------------------------------------
doom_switch() {
    if [[ "$1" == "everforest" ]]; then
        echo "   doom-emacs: no Everforest mapping, leaving unchanged"
        return
    fi

    local doom_theme_file="$DOOM_CONFIG_DIR/current-theme.el"
    if [[ ! -d "$DOOM_CONFIG_DIR" ]]; then
        echo "   doom-emacs: config dir not found, skipping"
        return
    fi

    local doom_theme
    case "$1" in
        gruvbox)    doom_theme="doom-gruvbox" ;;
        doom-one)   doom_theme="doom-one" ;;
        tokyonight) doom_theme="doom-tokyo-night" ;;
    esac

    printf "(setq doom-theme '%s)\n" "$doom_theme" > "$doom_theme_file"
    echo "   doom-emacs: theme -> $doom_theme"
}

# -------------------------------------------------------------------
# Run all
# -------------------------------------------------------------------
kitty_switch "$THEME"
tmux_switch "$THEME"
nvim_switch "$THEME"
bat_switch "$THEME"
doom_switch "$THEME"

echo "==> Done. Applied $THEME where supported."
