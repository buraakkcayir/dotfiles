# dotfiles

CachyOS + Hyprland (Lua) + DankMaterialShell (DMS) setup on an Acer Nitro AN515-46.
Dynamic colors are generated with Matugen so Hyprland, terminals, GTK/KDE apps, and Quickshell stay in sync with the active wallpaper.

<p align="center">
  <img src="assets/showcase.webp" width="96%" alt="Desktop showcase — Lock Screen, Acer Sense, dynamic Material 3 colors, wallpaper transitions, btop/fastfetch/cava" />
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

| Wallpaper Hub — Workspaces (Pin or Category Pool) | Wallpaper Hub — Gallery |
| :---: | :---: |
| <img src="assets/screenshots/wallpaper-hub-workspaces.webp" alt="Wallpaper Hub Workspaces" /> | <img src="assets/screenshots/wallpaper-hub-gallery.webp" alt="Wallpaper Hub Gallery" /> |

| Dolphin + Ghostty (Matched 0.60 Glass + Matugen) | Active-only Workspace Overview (`Super + X`) |
| :---: | :---: |
| <img src="assets/screenshots/dolphin.webp" alt="Dolphin and Ghostty" /> | <img src="assets/screenshots/overview.webp" alt="Workspace Overview" /> |

| Slanted Theme Picker (`Super + B`) | Drop Shelf (`Super + U`) |
| :---: | :---: |
| <img src="assets/screenshots/theme-picker.webp" alt="Theme Picker" /> | <img src="assets/screenshots/drop-shelf.webp" alt="Drop Shelf" /> |

<details>
<summary><b>More screenshots</b> (desktop, wallpaper hub settings, control center, dashboard, launcher, music, media, acer sense, keybinds, lockscreen)</summary>
<br />

| Desktop | Wallpaper Hub — Settings |
| :---: | :---: |
| <img src="assets/screenshots/desktop.webp" alt="Desktop" /> | <img src="assets/screenshots/wallpaper-hub-settings.webp" alt="Wallpaper Hub Settings" /> |

| Control Center | Dashboard & Calendar |
| :---: | :---: |
| <img src="assets/screenshots/control-center.webp" alt="Control Center" /> | <img src="assets/screenshots/dashboard.webp" alt="Dashboard" /> |

| Spotlight Launcher (`Super`) | Keybinds Cheatsheet (`Super + K`) |
| :---: | :---: |
| <img src="assets/screenshots/launcher.webp" alt="Launcher" /> | <img src="assets/screenshots/keybinds.webp" alt="Keybinds Cheatsheet" /> |

| Music Player (Synced Lyrics) | Media Popup |
| :---: | :---: |
| <img src="assets/screenshots/music-app.webp" alt="Music Player" /> | <img src="assets/screenshots/media.webp" alt="Media Popup" /> |

| Acer Sense (`acerSenseLocal`) | Lockscreen (`Super + L`) |
| :---: | :---: |
| <img src="assets/screenshots/acer-sense.webp" alt="Acer Sense" /> | <img src="assets/screenshots/lockscreen.webp" alt="Lockscreen" /> |

</details>

---

## What's Custom

Small fixes and plugins I wrote or forked to iron out day-to-day annoyances:

- **Wallpaper Hub (`config/dms/plugins/wallpaperHub/` + `scripts/wallpaper-hub`)** — Unified Material 3 Expressive wallpaper manager with three tabs: `Gallery` (category strip + 4×3 grid + quick assign), `Workspaces` (pin a fixed wallpaper or assign a random category pool per workspace without switching), and compact `Settings` (`awww` transitions, duration/FPS segmented controls, global auto-cycle, pause on battery, pause during fullscreen/GameMode, history undo). `Super + Shift + B` picks a random wallpaper, `Super + Ctrl + B` steps back.
- **Hidden DMS wallpaper layer (`Modules/WallpaperBackground.qml`)** — Keeps the desktop right-click menu alive while letting `awww` transitions render directly underneath and DMS dynamic seed colors stay synced.
- **Drop Shelf (`config/dms/plugins/dropShelf/`)** — A top-center drag-and-drop file shelf (`Super + U`) similar to Yoink/Dropover. Drop files in, switch workspaces, drag them back out or copy as `text/uri-list`. Items persist across restarts.
- **Acer Sense fork (`config/dms/plugins/acerSenseLocal/`)** — Detached fork of `dms-acer-sense` reshaped into a single Material 3 card with a collapsible Advanced section (`Hybrid` / `iGPU` / `dGPU` + `Force sleep dGPU`), two-way `PowerProfileWatcher` sync, D3cold-safe GPU polling, and unsupported `linuwu_sense` profiles filtered out.
- **Ghostty + Dolphin matched glass (`config/matugen/templates/ghostty.conf.tmpl` + `config/darklyrc`)** — Ghostty pulls live Matugen `surface_container_lowest` / `primary` colors and reloads on `SIGUSR2`. Both Dolphin (Darkly) and Ghostty use `0.60` background opacity under uniform Hyprland `0.88` window opacity and dual-Kawase blur (`size=6, passes=4, noise=0.008`).
- **Active-only Overview (`WorkspaceOverlays/`)** — Modifies DMS's Hyprland overview to hide empty workspaces, auto-scale the grid to the screen, and center it instead of pinning it to the top.
- **Originating-workspace launches (`Services/SessionService.qml`)** — Captures the active workspace when launching from Spotlight so slow apps still open where you triggered them (`hl.dsp.exec_cmd(..., { workspace = "<id> silent" })`). Tracked upstream in `duxlabs-dev/dux-shell#4793`.
- **Special-workspace focus guard (`Common/KeyboardFocus.qml`)** — Closing a bar popout on an empty workspace used to re-activate a hidden `special:` window and pull it back on screen; `captureActiveToplevel()` now ignores windows outside the focused workspace.
- **Clipboard thumbnail cache (`Modals/Clipboard/ClipboardThumbnail.qml`)** — Enables `cache: true` on clipboard image thumbnails to eliminate open lag.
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
| **Shell / Bar** | DankMaterialShell (DMS) | 14 QML overrides + local & registry plugins |
| **Theme / Wallpaper UI** | Quickshell | Custom slanted `theme-picker` (`wofi` fallback) |
| **Wallpaper Engine** | `awww` | Animated transitions |
| **Dynamic Colors** | Matugen | Syncs Hyprland, terminals, KDE/Qt, GTK3/4, Quickshell |
| **Session** | UWSM | `config/uwsm/env` and `env-hyprland` |
| **Terminal** | Ghostty | Alacritty as backup (live Matugen colors, `0.60` glass opacity) |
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
| **CPU** | AMD Ryzen 5 6600H |
| **GPU** | AMD Radeon 660M + NVIDIA RTX 3050 Mobile (4 GB VRAM) |
| **RAM** | 16 GB |
| **Wi-Fi** | MediaTek MT7922 (Wi-Fi 6E) |
| **Display** | `eDP-1` — `1920x1080@144Hz`, scale `1` |

Portability notes for other machines: [`docs/SETUP_NOTES.md`](docs/SETUP_NOTES.md)

---

## Structure

```text
dotfiles/
├── assets/screenshots/       # WebP showcase images (~2.7 MB total)
├── config/
│   ├── hypr/                 # Hyprland 0.57 Lua config, colors.lua, dms-cheatsheet
│   ├── dms/                  # settings.json, plugins.lock.json, local plugins (acerSenseLocal, dropShelf, wallpaperHub)
│   ├── ghostty/ alacritty/   # Terminal configs (live Matugen theming)
│   ├── qt6ct/                # Qt6 palette & fonts
│   ├── darklyrc              # Darkly opacity settings for Dolphin
│   ├── fontconfig/           # Google Sans Flex + JetBrainsMono Nerd Font Mono aliases
│   ├── matugen/              # Templates for GTK, KDE/Dolphin, Ghostty, Konsole, Hyprland, Quickshell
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
│   └── dms-shell-override/   # 14 customized DMS QML files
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
