# Helium

A complete Hyprland desktop for Fedora: one install script turns a plain Fedora 44 into a
keyboard-driven desktop with its own top bar, lock screen, three work modes and a set of
small tools that make Hyprland feel finished.

Built on [Hyprland](https://hyprland.org) (Lua config), [Noctalia](https://github.com/noctalia-dev/noctalia-shell)
(launcher, notifications, themes) and [Quickshell](https://quickshell.org) (the bar).

Home of the project: **https://git.linhex.com/kannan/helium** (also on GitHub: github.com/kannan983/helium).

## What you get

- **Top bar** (Quickshell): workspaces, layout switch, clock with calendar and world-clock globe,
  weather, updates, tray, notifications, one glyph for battery + Wi-Fi + volume, one for
  network (DNS, speed test, Tailscale), agent usage, keep-awake cup, power menu.
  The speed test needs Ookla's `speedtest` CLI in `~/.local/bin`; the Tailscale dots need Tailscale.
- **Modes**: Office / DevOps / Hacking (Super+F1/F2/F3). Each has its own ten workspaces,
  colours, wallpaper and Do Not Disturb setting; windows never move between modes.
- **Lock screen** that also locks before sleep, a screensaver, idle screen-off.
- **Multi-monitor**: workspaces 1-5 on the external screen, 6-10 on the laptop; screens that
  come and go are handled; lid closed while docked turns the laptop panel off.
- **Tools**: region screenshots with an editor (Satty), web apps (`helium-webapp-install`),
  wallpaper carousel with Wallhaven search, theme picker with Omarchy palettes, share picker
  for screen sharing (workspaces, windows or screens), reminders, Wi-Fi QR code.
- **X11 apps that misbehave** (toolbars and overlays opening as full windows) are floated
  automatically.

## Install

Fedora 44, Workstation or KDE. Run as your normal user:

```sh
git clone https://git.linhex.com/kannan/helium.git
cd helium
./install.sh            # add --sddm for the Helium login theme (SDDM / KDE spin only)
```

It enables three COPR repositories (Hyprland, Quickshell, Ghostty), installs the packages,
downloads Satty from its GitHub release, and copies the configs. Anything it would replace is
moved to `~/.local/share/helium/backup-<date>/` first. Log out and pick **Hyprland** at the
login screen. Your previous desktop stays installed and selectable.

COPR packages are built by their maintainers, not by Fedora; read what you enable.

## First steps

| Keys | Does |
|---|---|
| Super+K | every keybinding |
| Super+Space | launcher |
| Super+Enter | terminal (Ghostty) |
| Super+1..0 | workspaces of the current mode |
| Super+F1 / F2 / F3 | Office / DevOps / Hacking |
| Super+T | float / tile a window |
| Print | screenshot a region |
| Super+Ctrl+L | lock |

Make it yours:

- Monitors: top of `~/.config/hypr/hyprland.lua` (example rule included).
- Weather city: `[location] address` in `~/.config/noctalia/config.toml`.
- Apps a mode opens by itself: the `MODES` table in `hyprland.lua`.

## Layout

```
install.sh        installer
config/           hypr, quickshell/helium, noctalia, ghostty, btop, fontconfig, portal, systemd
plugins/          Noctalia plugins: keys, agents, themes, walls
bin/              helium-* scripts (installed to ~/.local/bin)
sddm/helium/      optional login theme
site/             the website
```

## Licence

GPL-3.0, see [LICENSE](LICENSE). Parts adapted from Omarchy, the elsewhen globe and Tabler Icons
keep their MIT notices, see [NOTICE](NOTICE).
