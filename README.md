# HeliumOS

A complete, keyboard-driven Hyprland desktop for Fedora. One install script turns a plain
Fedora 44 into a finished desktop: its own top bar, lock screen, three work modes, themes and
the small tools that a bare Hyprland is missing.

![HeliumOS desktop](site/public/screens/desktop.webp)

Home of the project: **https://git.linhex.com/kannan/heliumOS** (also on GitHub: github.com/kannan983/heliumOS).

## What HeliumOS offers you

- **A desktop that is ready on first login.** No week of config files: the bar, launcher,
  notifications, lock screen, screenshots, themes and multi-monitor rules are already wired up.
- **One bar that tells you everything.** Workspaces, layout, clock with calendar and a
  world-clock globe, weather, updates, tray, notifications, a single glyph for battery + Wi-Fi +
  volume, a single glyph for network (DNS, speed test, Tailscale), AI agent usage, a keep-awake
  cup and the power menu.
- **Modes for different kinds of work.** Office, DevOps and Hacking (Super+F1/F2/F3) each get
  their own ten workspaces, colours, wallpaper and Do Not Disturb setting. Switching is instant
  and windows never move between modes.
- **Every key in one place.** Super+K opens a searchable sheet of all keybindings.
- **Looks you can change in seconds.** A theme picker with 24 palettes (Omarchy themes
  included) and a wallpaper carousel with Wallhaven search; the bar, borders, terminal and
  btop follow the theme.
- **Laptop + monitor done right.** Workspaces 1-5 on the external screen, 6-10 on the laptop;
  screens that come and go are handled; closing the lid while docked turns the laptop panel off.
- **Fixes for apps that don't fit Hyprland.** X11 apps (Zoom and friends) that open toolbars
  and overlays as full windows get them floated automatically.
- **Safe to try.** Your old configs are backed up, your current desktop (GNOME or KDE) stays
  installed and selectable at login.

## What you can do with it

- **Work focused on a laptop alone or docked** to one or more monitors, without touching settings.
- **Keep work, DevOps and lab/hacking separate**: each mode keeps its own windows, look and
  notification rules, so a meeting screen never shows your lab.
- **Share your screen in calls** with a picker for whole workspaces, single windows or screens.
- **Take a screenshot** of a region (Print), mark it up in Satty, paste it anywhere.
- **Turn any website into an app** in the launcher (`helium-webapp-install <url>`).
- **Watch your AI coding agents**: usage and limits for Claude Code and Codex in the bar.
- **Set reminders, keep the screen awake, show your Wi-Fi as a QR code**, dim every screen in
  software, switch audio output with one key.
- **Make it yours**: everything is plain text (Hyprland Lua, QML, TOML) in your home folder.

## Screenshots

| Keybindings (Super+K) | Theme picker |
|---|---|
| ![Keybindings](site/public/screens/keybindings.webp) | ![Themes](site/public/screens/themes.webp) |

| Wallpaper carousel | Calendar |
|---|---|
| ![Wallpapers](site/public/screens/wallpapers.webp) | ![Calendar](site/public/screens/calendar.webp) |

## Install

Fedora 44, Workstation or KDE. Run as your normal user:

```sh
git clone https://git.linhex.com/kannan/heliumOS.git
cd heliumOS
./install.sh            # add --sddm for the HeliumOS login theme (SDDM / KDE spin only)
```

It enables three COPR repositories (Hyprland, Quickshell, Ghostty), installs the packages,
downloads Satty from its GitHub release and copies the configs. Anything it would replace is
moved to `~/.local/share/helium/backup-<date>/` first. Log out and pick **Hyprland** at the
login screen.

COPR packages are built by their maintainers, not by Fedora; read what you enable.

Built on [Hyprland](https://hyprland.org) (Lua config), [Noctalia](https://github.com/noctalia-dev/noctalia-shell)
(launcher, notifications, themes) and [Quickshell](https://quickshell.org) (the bar).

## First steps

| Keys | Does |
|---|---|
| Super+K | every keybinding |
| Super+Space | launcher |
| Super+Enter | terminal (Ghostty) |
| Super+1..0 | workspaces of the current mode |
| Super+F1 / F2 / F3 | Office / DevOps / Hacking |
| Super+T | float / tile a window |
| Super+Ctrl+Shift+T | theme picker |
| Super+Ctrl+Space | wallpaper carousel |
| Print | screenshot a region |
| Super+Ctrl+L | lock |

Make it yours:

- Monitors: top of `~/.config/hypr/hyprland.lua` (example rule included).
- Weather city: `[location] address` in `~/.config/noctalia/config.toml`.
- Apps a mode opens by itself: the `MODES` table in `hyprland.lua`.
- Speed test in the network panel: put Ookla's `speedtest` CLI in `~/.local/bin`. The
  Tailscale dots appear when Tailscale is installed.

## Layout

```
install.sh        installer
config/           hypr, quickshell/helium, noctalia, ghostty, btop, fontconfig, portal, systemd
plugins/          Noctalia plugins: keys, agents, themes, walls
bin/              helium-* commands (installed to ~/.local/bin)
sddm/helium/      optional login theme
site/             website (helium.linhex.com); screenshots in site/public/screens/
```

## Licence

GPL-3.0, see [LICENSE](LICENSE). Parts adapted from Omarchy, the elsewhen globe and Tabler Icons
keep their MIT notices, see [NOTICE](NOTICE).
