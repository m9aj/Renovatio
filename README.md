# Renovatio

A personalized **Hyprland (0.55+ Lua)** and **Quickshell** desktop environment for Arch Linux, originally forked from [`impasto`](https://github.com/andreumassanet/impasto).

## Features

- **Top Bar & Dynamic Island:** Classic, Glass, and Liquid surface styles with grouped/single-island layouts, notch/floating modes, workspace indicators, notifications, and live media/activity pills.
- **Control Center & Desktop Widgets:** Customizable grid of toggles, sliders, world clocks, weather, calendar, task board, and **Gemini Models** quota gauges (5-hour & weekly remaining via `agy usage --json`).
- **Calendar & Tasks Sync:**
  - **CalDAV (`vdirsyncer` + `khal`):** Configure server URL, username, and keyring-backed password in **Settings → Modules → Calendar**.
  - **Tududi:** Two-way sync between the Task Board, Calendar due dates, and a Tududi server in **Settings → Modules → Tasks (Tududi)**.
- **Appearance & Day/Night Scheduler:** Adaptive wallpaper-extracted palettes, scheduled or manual Day/Night theme and wallpaper switching, and live theme generation for `kitty`, `cava`, GTK, Qt, and more.
- **Hyprland Workflow:** Per-workspace startup apps (`Settings → Bar → Workspaces`), 3-finger horizontal workspace swipe and 3-finger vertical fullscreen toggle, `Super + L` layout cycling, `Super + Ctrl + Shift + [1–9, 0]` move-all-windows, and `renovatio` CLI (`~/.local/bin/renovatio`).

## Repository Layout

- [`home/`](home/) — User dotfiles, Hyprland Lua modules, Quickshell UI/scripts, wallpapers, fonts, and the `renovatio` CLI (deployed to `~/`).
- [`system/`](system/) — Root-owned configs for SDDM, `logind` power-key handling, and Polkit avatar helper (deployed to `/`).
- [`packages/`](packages/) — `pacman.txt` and `aur.txt` package lists.
- [`setup`](setup) — Installer, live-sync (`./setup sync`), and syntax checker (`./setup check`).

## Usage

```bash
./setup install       # Install dotfiles, packages, and system configs
./setup sync          # Sync repo changes to live ~/.config and ~/.local
./setup check         # Validate Python, Lua, Zsh, Bash, JSON, and TOML syntax
```
