# dotfiles

CachyOS + Hyprland (Lua) + DankMaterialShell (DMS) setup on an Acer Nitro AN515-46.
Dynamic colors are generated with Matugen so Hyprland, terminals, GTK/KDE apps, and Quickshell stay in sync with the active wallpaper.

<p align="center">
  <img src="assets/screenshots/terminal-showcase.webp" width="96%" alt="btop, fastfetch, and cava" />
</p>

<p align="center">
  <a href="#screenshots">Screenshots</a> ·
  <a href="#whats-custom">What's Custom</a> ·
  <a href="#components">Components</a> ·
  <a href="#installation">Installation</a> ·
  <a href="docs/KEYBINDS.md">Keybindings</a>
</p>

---

## Screenshots

| Active-only Workspace Overview (`Super + X`) | Drop Shelf (`Super + U`) |
| :---: | :---: |
| <img src="assets/screenshots/overview.webp" alt="Workspace Overview" /> | <img src="assets/screenshots/drop-shelf.webp" alt="Drop Shelf" /> |

| Acer Sense (`acerSenseLocal`) | Keybinds Cheatsheet (`Super + K`) |
| :---: | :---: |
| <img src="assets/screenshots/acer-sense-advanced.webp" alt="Acer Sense" /> | <img src="assets/screenshots/keybinds.webp" alt="Keybinds Cheatsheet" /> |

| Dolphin (Dark Selection + Blip Action) | Music Player (Synced Lyrics) |
| :---: | :---: |
| <img src="assets/screenshots/dolphin.webp" alt="Dolphin" /> | <img src="assets/screenshots/music-app.webp" alt="Music Player" /> |

<details>
<summary><b>More screenshots</b> (desktop, terminal, launcher, control center, battery, lockscreen, theme picker...)</summary>
<br />

| Desktop | Ghostty + fastfetch |
| :---: | :---: |
| <img src="assets/screenshots/desktop.webp" alt="Desktop" /> | <img src="assets/screenshots/terminal.webp" alt="Terminal" /> |

| Slanted Theme Picker (`Super + B`) | Spotlight Launcher (`Super`) |
| :---: | :---: |
| <img src="assets/screenshots/theme-picker.webp" alt="Theme Picker" /> | <img src="assets/screenshots/launcher.webp" alt="Launcher" /> |

| Control Center | Battery & Connected Devices |
| :---: | :---: |
| <img src="assets/screenshots/control-center.webp" alt="Control Center" /> | <img src="assets/screenshots/battery.webp" alt="Battery" /> |

| Acer Sense (Collapsed) | Lockscreen (`Super + L`) |
| :---: | :---: |
| <img src="assets/screenshots/acer-sense.webp" alt="Acer Sense Collapsed" /> | <img src="assets/screenshots/lockscreen.webp" alt="Lockscreen" /> |

| Screenshot Annotate (`Print`) | Dashboard & Calendar |
| :---: | :---: |
| <img src="assets/screenshots/annotate.webp" alt="Annotate Mode" /> | <img src="assets/screenshots/dashboard.webp" alt="Dashboard" /> |

| Media Player | Weather |
| :---: | :---: |
| <img src="assets/screenshots/media.webp" alt="Media Player" /> | <img src="assets/screenshots/weather.webp" alt="Weather" /> |

| Process List (`Super + Esc`) |
| :---: |
| <img src="assets/screenshots/process-list.webp" width="80%" alt="Process List" /> |

</details>

---

## What's Custom

Small fixes and plugins I wrote or forked to iron out day-to-day annoyances:

- **Drop Shelf (`config/dms/plugins/dropShelf/`)** — A top-center drag-and-drop file shelf (`Super + U`) similar to Yoink/Dropover. Drop files in, switch workspaces, drag them back out or copy as `text/uri-list`. Items persist across restarts.
- **Acer Sense fork (`config/dms/plugins/acerSenseLocal/`)** — Detached fork of `dms-acer-sense` reshaped into a single Material 3 card with a collapsible Advanced section (`Hybrid` / `iGPU` / `dGPU` + `Force sleep dGPU`), two-way `PowerProfileWatcher` sync, D3cold-safe GPU polling, and unsupported `linuwu_sense` profiles filtered out.
- **Active-only Overview (`WorkspaceOverlays/`)** — Modifies DMS's Hyprland overview to hide empty workspaces, auto-scale the grid to the screen, and center it instead of pinning it to the top.
- **Originating-workspace launches (`Services/SessionService.qml`)** — Captures the active workspace when launching from Spotlight so slow apps still open where you triggered them (`hl.dsp.exec_cmd(..., { workspace = "<id> silent" })`). Tracked upstream in `duxlabs-dev/dux-shell#4793`.
- **Special-workspace focus guard (`Common/KeyboardFocus.qml`)** — Closing a bar popout on an empty workspace used to re-activate a hidden `special:` window and pull it back on screen; `captureActiveToplevel()` now ignores windows outside the focused workspace.
- **Lockscreen focus fix (`Modules/Lock/LockSurface.qml`)** — Guards password field refocus behind `!lockContent.powerMenuOpen` (`duxlabs-dev/dux-shell#4727`).
- **Auto workspace compaction (`config/hypr/hyprland.lua`)** — Listens to `workspace.removed` and shifts remaining workspaces down gap-free while leaving an active empty workspace alone.
- **Dolphin & KDE contrast (`config/matugen/templates/kde.colors.tmpl`)** — Uses `primary_container` / `on_primary_container` for selection and hover states so Dolphin's `Size`/`Modified` columns and context menus stay readable with dark themes. Right-click menu is trimmed down to `Send via Blip`.
- **Clipboard persistence (`wl-clip-persist`)** — Keeps copied content alive after closing the source app without replacing DMS's clipboard UI.
- **Live accent helpers** — `cava-accent.service` updates `cava` gradients from the active Matugen color; `ff-accent` injects the accent into `fastfetch` at runtime.

---

## Components

| Category | Default | Notes |
| :--- | :--- | :--- |
| **Distro** | CachyOS Linux | Arch-based, rolling |
| **WM** | Hyprland 0.57 (Lua) | Popup blur, workspace compaction |
| **Shell / Bar** | DankMaterialShell (DMS) | 12 QML overrides + local & registry plugins |
| **Theme / Wallpaper UI** | Quickshell | Custom slanted `theme-picker` (`wofi` fallback) |
| **Wallpaper Engine** | `awww` | Animated transitions |
| **Dynamic Colors** | Matugen | Syncs Hyprland, terminals, KDE/Qt, GTK3/4, Quickshell |
| **Session** | UWSM | `config/uwsm/env` and `env-hyprland` |
| **Terminal** | Ghostty | Alacritty as backup (`#131318`, `0.92` opacity) |
| **Fonts** | Google Sans Flex / JetBrainsMono Nerd Font Mono | `fontconfig`, GTK 3/4, KDE, `qt6ct`, Zen Browser |
| **Shell Prompt** | Zsh + Powerlevel10k | With `ff-accent` wrapper |
| **File Manager** | Dolphin | Popup blur, cleaned right-click menu (`Send via Blip`) |
| **Default Apps** | DMS Notepad, Loupe, Celluloid, Papers, File Roller | Set in `config/mimeapps.list` |
| **Monitor / Audio** | `btop`, `cava`, `fastfetch` | DMS Process List on `Super + Esc` |
| **Cursor / GTK** | `Bibata-Modern-Classic` (24px) / `adw-gtk3-dark` | `breeze-dark` icons |

Plugin details and lockfile: [`packages/dms-plugins.md`](packages/dms-plugins.md)

---

## Hardware

| Component | Details |
| :--- | :--- |
| **Model** | Acer Nitro AN515-46 |
| **Kernel** | `7.4.0-3-cachyos` |
| **CPU** | AMD Ryzen 5 6600H (6C / 12T) |
| **GPU** | AMD Radeon 660M/680M + NVIDIA RTX 3050 Mobile (PRIME offload) |
| **RAM** | 16 GB |
| **Wi-Fi** | MediaTek MT7922 (Wi-Fi 6E) |
| **Display** | `eDP-1` — `1920x1080@144Hz`, scale `1` |

Portability notes for other machines: [`docs/SETUP_NOTES.md`](docs/SETUP_NOTES.md)

---

## Structure

```text
dotfiles/
├── assets/screenshots/       # WebP showcase images (~2.9 MB total)
├── config/
│   ├── hypr/                 # Hyprland 0.57 Lua config, colors.lua, dms-cheatsheet
│   ├── dms/                  # settings.json, plugins.lock.json, local plugins (acerSenseLocal, dropShelf)
│   ├── ghostty/ alacritty/   # Terminal configs
│   ├── fontconfig/           # Google Sans Flex + JetBrainsMono Nerd Font Mono aliases
│   ├── matugen/              # Templates for GTK, KDE/Dolphin, Konsole, Hyprland, Quickshell
│   ├── quickshell/           # Slanted theme-picker
│   ├── gtk-3.0/ gtk-4.0/     # GTK settings and CSS
│   ├── fastfetch/ btop/ cava/
│   ├── systemd/user/         # cava-accent.service & optional apple-ntfy-listen.service
│   ├── uwsm/                 # Session environment variables
│   ├── kservicemenurc        # Hides default Dolphin Share / KDE Connect actions
│   ├── kdeglobals.snippet    # Default terminal & font snippet for KDE
│   ├── mimeapps.list         # Default app associations
│   ├── gamemode.ini          # Optional gaming profile
│   └── topgrade.toml         # Optional updater config
├── local-share/
│   ├── applications/         # Ghostty and DMS Notepad desktop entries
│   ├── kio/servicemenus/     # Hides duplicate Ghostty entry, adds Send via Blip
│   └── dms-shell-override/   # 12 customized DMS QML files
├── home/                     # .zshrc and .gtkrc-2.0
├── scripts/                  # wallpaper-*, ff-accent, cava-accent-sync, ocr-capture, gpu-run, librepods-*, apple-*
├── packages/                 # core.txt, optional.txt, dms-plugins.md
├── docs/                     # KEYBINDS.md, SETUP_NOTES.md, AI_INSTALL_PROMPT.md
└── install.sh                # Backup-first installer with --dry-run
```

---

## Installation

`install.sh` backs up existing files to `~/.dotfiles-backup-<timestamp>/` before linking. Read it before running.

```bash
git clone https://github.com/buraakkcayir/dotfiles.git ~/dotfiles
cd ~/dotfiles

# Official repo packages
grep -vE '^\s*(#|$)' packages/core.txt | sudo pacman -S --needed -

# Preview, then install (use --copy to copy instead of symlinking)
chmod +x install.sh
./install.sh --dry-run
./install.sh
# Optional flags: --no-shell | --no-dms-overrides | --with-ntfy-service
```

AUR packages (via `paru` / `yay`): `dms-shell-bin`, `dux-greeter-bin`, `quickshell-git`, `matugen-bin`, `awww-git`, `ttf-google-sans-flex-variable`, `apple-sf-fonts`, `bibata-cursor-theme`, `zsh-theme-powerlevel10k`, `wofi`.

After installing:
1. Merge [`config/kdeglobals.snippet`](config/kdeglobals.snippet) into `~/.config/kdeglobals` under `[General]`.
2. Adjust monitor (`eDP-1`), keyboard layout (`tr`), `hl.device` entries, and `AQ_DRM_DEVICES` using [`docs/SETUP_NOTES.md`](docs/SETUP_NOTES.md).
3. Put wallpapers in `~/Pictures/Wallpapers` and press `Super + B`.
4. Run `hyprctl reload` (or log out and back in).

For `acerSenseLocal`'s `Force sleep dGPU` button:
```bash
sudo install -m 755 ~/.config/dms/plugins/acerSenseLocal/helper/acer-ctl /usr/local/bin/acer-ctl
```

Full keybindings and touchpad gestures: [`docs/KEYBINDS.md`](docs/KEYBINDS.md).
If you prefer delegating the install/adaptation to a coding agent, see [`docs/AI_INSTALL_PROMPT.md`](docs/AI_INSTALL_PROMPT.md).

---

## Optional Extras

See [`packages/optional.txt`](packages/optional.txt) for the full list.

- **AirPods / Apple battery bridge:** `librepods`, `libimobiledevice`, `android-tools` (`scripts/librepods-*`, `scripts/apple-*`)
- **OCR capture:** `tesseract` + `tesseract-data-eng` + `tesseract-data-tur` (`scripts/ocr-capture`)
- **Hybrid GPU gaming:** `nvidia-prime`, `gamemode`, `mangohud` (`scripts/gpu-run <cmd>`)
- **CLI tools:** `fzf`, `ripgrep`, `fd`, `bat`, `eza`, `micro`, `topgrade`
- **Browser RAM sync:** `profile-sync-daemon` (`psd.service`)

---

## License

[MIT](LICENSE)
