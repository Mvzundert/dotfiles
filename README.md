# THE CRANKY DEVELOPER'S MANIFESTO

I am developing this project for the sole purpose of my own enjoyment.
I make no promises about release date, features, usability, stability,
practicality, or compliance with any normal standards of software
development.

In pursuit of my unhindered enjoyment of this project, the only end-user
I choose to care about in this project is myself, and maybe a few select
friends. The timeline, the features, and the implementation are all
solely at my discretion. I reserve the right to make arbitrary decisions,
and change them at a moment's notice, without owing anyone an explanation.

If you see something here you like, you're welcome to fork the code under
the terms of the LICENSE and do as you wish with it.

If you're still intent on treating this as a viable project, you're welcome
to submit issues and pull requests. I may respond, or I may leave it sitting
indefinitely. If I ignore your bug report or brilliant contribution until
doomsday, don't take it personally.

If you decide to try and _use_ this software, you're taking your sanity
into your own hands. As long as it runs on my machine, that is all I care
about. It may be unstable, or not support your system. I offer neither
warranty nor technical support.

Long story short, I'm just coding for the love of coding!!

# DotFiles

My personal dotfiles, managed across macOS and Linux. Installer available at `./tools/install/install.sh`.

> **Note:** You'll need to manage dependencies yourself if you cherry-pick configs without running the full installer.

# Shells

## Fish
Opinionated Fish config with Starship prompt, zoxide navigation, fnm Node management, fzf integration, and per-OS key bindings. Config lives in `shells/fish/`.

# Terminal Emulators

## Kitty (primary)
GPU-accelerated terminal with Tokyo Night theme. Per-OS settings for font size and opacity:
- **macOS**: font_size 20, opacity 1.0
- **Linux**: font_size 14, opacity 0.9

Config lives in `tools/tui/kitty/`.

## Ghostty
Alternative terminal config. Lives in `tools/tui/ghostty/`.

## Others
Configs for Alacritty (`tools/tui/alacritty/`) and WezTerm (`tools/tui/wezterm/`) are also available.

## Fastfetch
System info fetch, custom config at `tools/tui/fastfetch/config.jsonc`.

# Tmux

Terminal multiplexer with TPM plugin manager, vim-style navigation, and fzf session switching.

Key commands:
- `prefix + z`: zoom in on current pane (toggle)
- `prefix + ,`: rename current window
- `prefix + R`: Reload tmux configuration
- `prefix + 1-9`: go to window
- `prefix + n`: next window
- `prefix + p`: previous window
- `prefix + q`: close pane
- `prefix + Q`: close window (confirmation)

Config lives in `tools/multiplex/tmux/`.

# Neovim

Config lives in `tools/nvim/`. Uses Neovim 0.12+ native features:
- **Plugin manager**: `vim.pack.add()` (replaces lazy.nvim)
- **LSP**: `vim.lsp.config()` / `vim.lsp.enable()` with mason for binary management
- **Treesitter**: native `vim.treesitter.ensure_installed`
- **Inline completion**: native `vim.lsp.inline_completion.enable()`
- **Plugins**: blink.cmp (completion), conform.nvim (format), snacks.nvim (picker/zen/terminal), gitsigns.nvim, noice.nvim, which-key.nvim, bufferline.nvim, oil.nvim, trouble.nvim, todo-comments.nvim, markview.nvim, cloak.nvim, mini.nvim, friendly-snippets, tokyonight.nvim (theme)

# Tools

## Window Managers (Linux)
- **Hyprland** — `tools/wayland/hypr/` — compositor with Hypridle/Hyprlock
- **Sway** — `tools/wayland/sway/` — i3-compatible Wayland compositor
- **Cosmic** — `tools/wayland/cosmic/` — COSMIC desktop environment config

## Wayland Utilities
- **Waybar** — `tools/wayland/waybar/` — status bar (shared across WMs)
- **Wofi** — `tools/wayland/wofi/` — application launcher
- **Dunst** — `tools/wayland/dunst/` — notification daemon
- **Kanshi** — `tools/wayland/kanshi/` — multi-monitor profiles (Home/Office/Traveling/Presentation)
- **Applications** — `tools/wayland/applications/` — desktop entries and app overrides
- **Services** — `tools/wayland/services/` — systemd user service files

### Fedora Atomic (Sway)
The Fedora-specific Sway profile uses Fedora's packaged configuration layering,
so it does not replace `~/.config/sway/config`. After Sway and its dependencies
are available on the system, run:

```bash
./tools/wayland/install-fedora.sh
sway --validate --verbose
```

The helper backs up existing files before linking the Fedora Sway, Waybar,
Wofi, Dunst, Kanshi, and helper-script configs. It does not install packages.
It also leaves an existing `~/.config/sway/config` untouched; ensure that file
still loads Fedora's `config.d` snippets. Review `~/.config/kanshi/config` for
your monitor identifiers. A starter
dependency list is in `tools/wayland/fedora-packages.txt`; install the missing
packages from that list with:

```bash
rpm-ostree install $(grep -Ev '^[[:space:]]*(#|$)' tools/wayland/fedora-packages.txt)
```

Then reboot into the new deployment. The Sway overlay uses `swaybg` as a
wallpaper fallback when `swww` is unavailable. Waybar's icon glyphs expect a
Nerd Font; JetBrainsMono Nerd Font is the repo's recommended font.

## Scripts
Handy utilities in `tools/scripts/`:
- `idle.sh` — Caffeine toggle (supports Hyprland & Sway)
- `powermenu.sh` — Power menu for Wayland sessions
- `any2pdf.sh` — Convert any file to PDF
- `random_wallpaper.sh` — Wallpaper rotation via swww
- `cosmic-clip.sh` — COSMIC clipboard helper + systemd service
- `laptoplid.sh` — Laptop lid action handler
- `sddm-setup.sh` — SDDM display manager setup
- `theme-switch.sh` — Switch between light/dark themes
- `install-treesitter-parsers.sh` — Install Neovim Treesitter parsers
- `*.fedora` variants — Fedora-specific versions of `idle`, `powermenu`, and `random_wallpaper`

## macOS
- **Homebrew**: `tools/homebrew/Brewfile` (328+ formulae and casks)

## Arch Linux
- **Package lists**: `tools/arch/{official,aur}_pkglist.txt`
- **Setup scripts**: `full_system_setup.sh`, `install_packages.sh`, `install_config.sh`, `audit_arch.sh`
- **Pacman config**: `tools/arch/pacman.conf`

## Containers
- **Distrobox** — `tools/distrobox/distrobox.ini` — container definitions for development boxes

## Prompt
Starship prompt at `tools/prompt/starship.toml` — git status, 9+ language modules, Docker context, hostname/LAN IP (SSH only).

## Other Tools
- **Bat** — `tools/bat/config` (Dracula theme)
- **Eza** — 14 theme files in `tools/eza/themes/`
- **SSH helpers** — `tools/ssh/` (minimal remote configs)
- **Doom Emacs** (archival) — `tools/doom-emacs/`
- **StyLua** — `tools/nvim/.stylua.toml`

# Prerequisites

- Git
- Fish shell
- Kitty terminal (or Ghostty)
- Neovim 0.12+
- Starship prompt
- Homebrew (macOS)
- Nerd Font (JetBrainsMono Nerd Font recommended)
- swww (wallpaper engine, Linux)

# Installer

The entry point is `tools/install/install.sh`. It symlinks the configs in this repo to the appropriate locations under `~/.config/` (and other expected paths). Platform-specific helpers live alongside it:
- `tools/install/osx.sh` — macOS-specific setup
- `tools/install/brew.sh` — Homebrew bundle handling

# Usage

Run the installer to symlink configs:

```bash
./tools/install/install.sh
```

Or symlink individual configs manually to `~/.config/`.
