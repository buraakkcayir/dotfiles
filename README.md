<div align="center">

# ❄️ CachyOS Hyprland + DMS Dotfiles

<p align="center">
  <b>A minimal, Matugen-synced CachyOS + Hyprland (Lua) + DankMaterialShell desktop setup.</b>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/OS-CachyOS%20%2F%20Arch-1793D1?style=for-the-badge&logo=arch-linux&logoColor=white" alt="OS" />
  <img src="https://img.shields.io/badge/WM-Hyprland%200.57%20(Lua)-58E1FF?style=for-the-badge&logo=wayland&logoColor=0f1117" alt="Hyprland" />
  <img src="https://img.shields.io/badge/Terminal-Ghostty-313244?style=for-the-badge" alt="Ghostty" />
  <img src="https://img.shields.io/badge/Shell-DMS%20%2B%20Quickshell-8B9BFF?style=for-the-badge" alt="DMS" />
  <img src="https://img.shields.io/badge/Theme-Matugen%20Dynamic-E6BAD7?style=for-the-badge" alt="Matugen" />
  <img src="https://img.shields.io/badge/License-MIT-success?style=for-the-badge" alt="License" />
</p>

<p align="center">
  <a href="#%EF%B8%8F-showcase">Showcase</a> •
  <a href="#-components">Components</a> •
  <a href="#-pc-setup">PC Setup</a> •
  <a href="#-installation">Installation</a> •
  <a href="#-install-with-an-ai-agent">AI Agent Install</a> •
  <a href="#%EF%B8%8F-keybindings">Keybindings</a> •
  <a href="#-optional-tools--recommendations">Optional Tools</a>
</p>

</div>

---

## 🖼️ Showcase

<div align="center">
  <img src="assets/screenshots/desktop.png" width="95%" alt="Desktop Preview" />
</div>

<br />

| Terminal (`Ghostty` + `fastfetch`) | Slanted Theme / Wallpaper Picker (Quickshell) |
| :---: | :---: |
| <img src="assets/screenshots/terminal.png" alt="Terminal" /> | <img src="assets/screenshots/theme-picker.png" alt="Theme Picker" /> |

| Dolphin (Cleaned Menu & Dark Contrast) | Workspace Overview (`Super + X`, Active Only) |
| :---: | :---: |
| <img src="assets/screenshots/dolphin.png" alt="Dolphin" /> | <img src="assets/screenshots/overview.png" alt="Workspace Overview" /> |

| Drop Shelf (`Super + U`, Drag & Drop) | Keybinds Cheatsheet (`Super + K`) |
| :---: | :---: |
| <img src="assets/screenshots/drop-shelf.png" alt="Drop Shelf" /> | <img src="assets/screenshots/keybinds.png" alt="Keybinds Cheatsheet" /> |

| Acer Sense (Material 3 Single Page) | Acer Sense (Advanced: `iGPU` / `dGPU` / Sleep) |
| :---: | :---: |
| <img src="assets/screenshots/acer-sense.png" alt="Acer Sense" /> | <img src="assets/screenshots/acer-sense-advanced.png" alt="Acer Sense Advanced" /> |

| DMS Control Center | Battery & Connected Devices (Canvas Icons) |
| :---: | :---: |
| <img src="assets/screenshots/control-center.png" alt="Control Center" /> | <img src="assets/screenshots/battery.png" alt="Battery" /> |

| DMS Spotlight Launcher | Screenshot Annotate Mode (10 Vibrant Colors) |
| :---: | :---: |
| <img src="assets/screenshots/launcher.png" alt="Launcher" /> | <img src="assets/screenshots/annotate.png" alt="Annotate Mode" /> |

| DMS Dashboard & Calendar | DMS Media Player |
| :---: | :---: |
| <img src="assets/screenshots/dashboard.png" alt="Dashboard" /> | <img src="assets/screenshots/media.png" alt="Media Player" /> |

| DMS Weather Forecast | Music Player (Synced Lyrics View) |
| :---: | :---: |
| <img src="assets/screenshots/weather.png" alt="Weather" /> | <img src="assets/screenshots/music-app.png" alt="Music App" /> |

<div align="center">
  <b>Lockscreen</b><br />
  <img src="assets/screenshots/lockscreen.png" width="90%" alt="Lockscreen" />
</div>

<div align="center">
  <b>DMS System Monitor / Process List (<code>Super + Esc</code>)</b><br />
  <img src="assets/screenshots/process-list.jpg" width="85%" alt="DMS Process List" />
</div>

---

## 🧩 Components

| Category | Default | Fallback / Notes |
| :--- | :--- | :--- |
| **Distro** | [CachyOS Linux](https://cachyos.org/) | Arch-based, rolling release |
| **Window Manager** | [Hyprland 0.57](https://hyprland.org/) | Lua config, popup blur, auto workspace compaction |
| **Desktop Shell & Bar** | DankMaterialShell (DMS) | 11 targeted QML overrides + pinned registry & local plugins |
| **Theme / Wallpaper UI** | [Quickshell](https://quickshell.outfoxxed.me/) | Custom slanted `theme-picker` (with `wofi` fallback) |
| **Wallpaper Engine** | `awww` | Smooth animated transitions |
| **Dynamic Colors** | [Matugen](https://github.com/InioX/matugen) | Syncs Hyprland, terminals, KDE/Qt, GTK3/4, and Quickshell |
| **Session Manager** | UWSM | `config/uwsm/env` and `env-hyprland` |
| **Clipboard Persistence** | `wl-clip-persist` | Keeps clipboard alive after source app closes |
| **Terminal** | **Ghostty** | Alacritty (backup) — both matched to `#131318`, `JetBrainsMono Nerd Font Mono`, `0.92` opacity |
| **UI Font** | **Google Sans Flex** | `fontconfig`, GTK 3/4, KDE, Zen Browser (`JetBrainsMono Nerd Font Mono` for mono) |
| **Shell** | Zsh + Powerlevel10k | `ff-accent` wrapper for wallpaper-synced `fastfetch` |
| **File Manager** | **Dolphin** | Popup blur enabled; cleaned right-click menu (`Send via Blip` only, Purpose Share/KDE Connect hidden) |
| **Text Editor** | **DMS Notepad** | `gnome-text-editor`, `kate` (fallbacks) |
| **Image Viewer** | **Loupe** | `imv` (fallback) |
| **Video Player** | **Celluloid** | `mpv` (fallback) |
| **PDF / Archives** | **Papers** / **File Roller** | `xdg-mime` configured in `config/mimeapps.list` |
| **Task Manager** | **DMS Process List** (`Super+Esc`) | `btop` (`Ctrl+Shift+Esc`) |
| **Calculator / Disks** | **GNOME Calculator** / **GParted** | DMS `calculator` plugin also installed |
| **CLI / Audio Tools** | `btop`, `cava`, `fastfetch` | Includes `cava-accent-sync` and `ff-accent` |
| **Cursor & GTK** | `Bibata-Modern-Classic` (24px) / `adw-gtk3-dark` | `breeze-dark` icon theme |

Full DMS plugin list: [`packages/dms-plugins.md`](packages/dms-plugins.md)

### Highlights & Custom QML Overrides
- **DMS Shell Overrides (`local-share/dms-shell-override/`):** Only the 11 customized QML files are tracked:
  - `BluetoothTile.qml` & `BluetoothDetail.qml`: live AirPods battery subtitle & `librepods-bridge.sh` integration
  - `TrayMenuManager.qml`: hides `librepods` tray icon while keeping D-Bus SNI alive
  - `BatteryPopoutContent.qml` & `BatteryDeviceList.qml`: unified 6-device battery list with dedupe, `lastSeen`, stale/offline styling, and custom QML `Canvas` L/R/Case icons
  - `LockSurface.qml`: focus fallback fix (`duxlabs-dev/dux-shell#4727`) including power menu guard (`!lockContent.powerMenuOpen`)
  - `MarkupToolbar.qml` & `AnnotationLayer.qml`: 10 vibrant annotation colors with true red (`#ef4444`) default
  - `HyprlandOverview.qml` & `OverviewWidget.qml`: centered bird's-eye overview showing **only active/occupied workspaces** with dynamic scaling & M3 workspace badges
  - `SessionService.qml`: spawns apps on the **originating workspace** captured at launch time (`duxlabs-dev/dux-shell#4793`)
- **Custom Local DMS Plugins (`config/dms/plugins/`):**
  - `acerSenseLocal`: detached Acer Nitro AN515-46 fork with M3 single-page UI, collapsible Advanced panel, two-way `PowerProfileWatcher` sync, D3cold-safe reads, and `Force sleep dGPU`
  - `dropShelf`: macOS Yoink/Dropover-inspired top-center drag-and-drop file shelf (`Super + U`)
- **Auto Workspace Compaction:** `hl.on("workspace.removed", ...)` shifts occupied workspaces down gap-free (`1, 2, 4` → `1, 2, 3`) while protecting the active empty workspace.
- **Dynamic Accent Services:** `cava-accent.service` auto-regenerates `cava` gradients from the active Matugen/KDE accent color; `ff-accent` injects the accent palette into `fastfetch` at runtime.
- **Keybinds Cheatsheet:** `Super + K` opens DMS's native keybind overlay fed from `config/hypr/dms-cheatsheet/hyprland.lua`.
- **Screenshot Annotate Mode:** `Print` launches `dms screenshot --hud off --annotate` directly in draw mode.

---

## 💻 PC Setup

| Component | Details |
| :--- | :--- |
| **Model** | Acer Nitro AN515-46 |
| **Kernel** | `7.4.0-3-cachyos` |
| **CPU** | AMD Ryzen 5 6600H (6C / 12T) |
| **iGPU / dGPU** | AMD Radeon 660M/680M + NVIDIA GeForce RTX 3050 Mobile (PRIME offload) |
| **RAM** | 16 GB |
| **Wi-Fi** | MediaTek MT7922 (Wi-Fi 6E) |
| **Display** | `eDP-1` — `1920x1080@144Hz`, scale `1` |

Hardware-specific tweaks and portability notes: [`docs/SETUP_NOTES.md`](docs/SETUP_NOTES.md)

---

## 📂 Repository Structure

```text
dotfiles/
├── assets/screenshots/       # Showcase screenshots (sanitized)
├── config/                   # Sanitized configs symlinked into ~/.config/
│   ├── hypr/                 # Hyprland 0.57 Lua config + dms modules + colors.lua
│   ├── ghostty/              # Primary terminal config (config.ghostty)
│   ├── alacritty/            # Backup terminal config (alacritty.toml)
│   ├── dms/                  # DMS settings, plugins.lock.json, updater script
│   ├── matugen/              # config.toml & templates (GTK, KDE, Konsole, Hyprland, Quickshell)
│   ├── quickshell/           # theme-picker (shell.qml + list.sh)
│   ├── fastfetch/            # Accent-synced fastfetch config (localip removed)
│   ├── btop/ & cava/         # System monitor & audio visualizer
│   ├── gtk-3.0/ & gtk-4.0/   # GTK dark theme settings, gtk.css, bookmarks.example
│   ├── systemd/user/         # cava-accent.service & optional apple-ntfy-listen.service
│   ├── uwsm/                 # Wayland/Hyprland environment variables
│   ├── apple-ntfy.env.example# Template for private APPLE_NTFY_TOPIC
│   ├── kdeglobals.snippet    # TerminalApplication=ghostty snippet
│   ├── mimeapps.list         # Default app associations (Loupe, Celluloid, Papers, etc.)
│   ├── gamemode.ini          # Optional gaming performance profile
│   └── topgrade.toml         # Optional unified system updater
├── local-share/
│   ├── applications/         # com.mitchellh.ghostty.desktop, dms-notepad.desktop
│   ├── kio/servicemenus/     # Hides duplicate Ghostty entry in Dolphin
│   └── dms-shell-override/   # 8 customized DMS QML override files
├── home/                     # .zshrc and .gtkrc-2.0 (personal aliases stripped)
├── scripts/                  # wallpaper-*, ff-accent, cava-accent-sync, ocr-capture, gpu-run, librepods-*, apple-*
├── packages/                 # core.txt, optional.txt, dms-plugins.md
├── docs/                     # KEYBINDS.md, SETUP_NOTES.md, AI_INSTALL_PROMPT.md
└── install.sh                # Safe, backup-first installer with --dry-run
```

---

## ⚡ Installation

> **Warning:** Always review install scripts before running them. `install.sh` automatically backs up any existing files to `~/.dotfiles-backup-<timestamp>/` before linking.

### 1. Clone the repository
```bash
git clone https://github.com/buraakkcayir/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

### 2. Install packages
Core packages are listed in [`packages/core.txt`](packages/core.txt):
```bash
# Official repository packages
grep -vE '^\s*(#|$)' packages/core.txt | sudo pacman -S --needed -
```
> Install AUR/CachyOS packages (`dms`, `quickshell-git`, `matugen-bin`, `awww-git`, `bibata-cursor-theme`, `zsh-theme-powerlevel10k`, `wofi`) using `paru` or `yay`.

### 3. Dry-run and install
```bash
chmod +x install.sh
./install.sh --dry-run             # Preview changes first
./install.sh                       # Symlink configs (pass --copy to copy instead)
# Optional flags: --no-shell | --no-dms-overrides | --with-ntfy-service
```

### 4. Adapt to your hardware
- Merge [`config/kdeglobals.snippet`](config/kdeglobals.snippet) into `~/.config/kdeglobals` so KDE apps open Ghostty.
- Check [`docs/SETUP_NOTES.md`](docs/SETUP_NOTES.md) to adjust monitor (`eDP-1`), keyboard layout (`tr`), `hl.device` entries, and hybrid GPU (`AQ_DRM_DEVICES`).
- For optional `ntfy.sh` battery tracking, copy `config/apple-ntfy.env.example` to `~/.config/apple-ntfy.env`, set your private topic, and enable the user service.
- Put your wallpapers in `~/Pictures/Wallpapers` and press `SUPER + Shift + B` to pick one and sync Matugen colors.
- Run `hyprctl reload` or log out and back in.

---

## 🤖 Install with an AI Agent

Want to clone this repo and have an AI coding agent (Antigravity, Claude Code, Codex, Cursor, OpenCode, etc.) safely install and adapt it to your hardware? Use the ready-made prompt in:

👉 **[`docs/AI_INSTALL_PROMPT.md`](docs/AI_INSTALL_PROMPT.md)**

---

## ⌨️ Keybindings

Full categorized keybindings and touchpad gestures: **[`docs/KEYBINDS.md`](docs/KEYBINDS.md)**

---

## ✨ Optional Tools & Recommendations

See [`packages/optional.txt`](packages/optional.txt) for the full list. Highlights:
- **AirPods / Apple Battery Bridge:** `librepods`, `libimobiledevice` (`ideviceinfo`), `android-tools` (`adb`), plus `scripts/librepods-watch`, `scripts/librepods-bridge.sh`, `scripts/airpods-game-watch`, `scripts/apple-battery-read`, `scripts/apple-ntfy-listen`
- **OCR Capture:** `tesseract` + `tesseract-data-eng` + `tesseract-data-tur` (`scripts/ocr-capture`)
- **Hybrid GPU Gaming:** `nvidia-prime`, `gamemode`, `mangohud` (`scripts/gpu-run <cmd>`)
- **Maintenance:** `topgrade` (`config/topgrade.toml`)
- **CLI Productivity:** `fzf`, `ripgrep`, `fd`, `bat`, `eza`, `micro`
- **Browser RAM Sync:** `profile-sync-daemon` (`psd.service`) for faster browser startup and lower SSD wear
- **Backup Apps:** `alacritty`, `imv`, `mpv`, `kate`

---

## 📜 License

Licensed under the [MIT License](LICENSE).
