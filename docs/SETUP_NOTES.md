# Hardware & Setup Notes

These dotfiles were built and tested on the laptop below. Review hardware-specific lines before deploying on a different machine.

## Tested PC Setup

| Component | Specification |
| :--- | :--- |
| **Model** | Acer Nitro AN515-46 |
| **OS** | CachyOS Linux (Arch-based, rolling) |
| **CPU** | AMD Ryzen 5 6600H (6C / 12T) |
| **iGPU** | AMD Radeon 660M / 680M (Rembrandt) |
| **dGPU** | NVIDIA GeForce RTX 3050 Mobile (hybrid / PRIME offload) |
| **RAM** | 16 GB (~14 GiB usable) |
| **Wi-Fi** | MediaTek MT7922 (802.11ax) |
| **Display** | Internal `eDP-1` — `1920x1080@144Hz`, scale `1` |
| **Session** | Wayland — Hyprland 0.57 (Lua config) + UWSM |

## What to Adapt for Your Machine

1. **Monitor config (`config/hypr/hyprland.lua` and `config/hypr/dms/outputs.lua`)**:
   - Update `eDP-1` and `1920x1080@144` to match your `hyprctl monitors` output.
2. **Keyboard & input devices (`config/hypr/hyprland.lua`)**:
   - Change `kb_layout = "tr"` and `kb_variant = "tqdead"` to match your layout.
   - Remove or update `hl.device({ name = ... })` blocks using `hyprctl devices` (they match this laptop's touchpad and mice).
3. **Hybrid GPU (`config/uwsm/env-hyprland`)**:
   - `AQ_DRM_DEVICES=/dev/dri/card2:/dev/dri/card1` drives the display on the AMD iGPU and keeps NVIDIA for offload.
   - On single-GPU systems or different card indices, comment out this line or verify via `ls -l /dev/dri/by-path`.
   - Launch specific apps/games on the NVIDIA dGPU with `scripts/gpu-run <command>`.
4. **Terminals & KDE integration**:
   - Default terminal is **Ghostty** (`config/ghostty/config.ghostty`), with **Alacritty** (`config/alacritty/alacritty.toml`) as backup. Both match `#131318`, `SF Mono 11`, `opacity 0.92`, `block` cursor, and `100000` scrollback.
   - Merge `config/kdeglobals.snippet` into `~/.config/kdeglobals` so Dolphin launches Ghostty, and keep `local-share/kio/servicemenus/com.mitchellh.ghostty.desktop` to hide the duplicate right-click entry.
   - Optionally apply GNOME Text Editor preferences:
     ```bash
     gsettings set org.gnome.TextEditor show-line-numbers true
     gsettings set org.gnome.TextEditor highlight-current-line true
     gsettings set org.gnome.TextEditor show-map true
     gsettings set org.gnome.TextEditor custom-font 'SF Mono 11'
     gsettings set org.gnome.TextEditor spellcheck false
     gsettings set org.gnome.TextEditor indent-style 'space'
     gsettings set org.gnome.TextEditor tab-width 4
     ```
5. **Optional AirPods & Apple battery bridge**:
   - `librepods-watch` & `airpods-game-watch` are commented out by default in `config/hypr/hyprland.lua` for portability — uncomment if you use LibrePods / AirPods.
   - For `apple-ntfy-listen`, copy `config/apple-ntfy.env.example` to `~/.config/apple-ntfy.env`, set `APPLE_NTFY_TOPIC`, and run `./install.sh --with-ntfy-service` followed by `systemctl --user enable --now apple-ntfy-listen.service`.
   - Optional custom game list for `airpods-game-watch`: `~/.config/airpods-game-watch.list`.
6. **DMS QML overrides**:
   - Only the 8 customized QML files are included under `local-share/dms-shell-override/`. Re-check them after major DMS updates (note: the `LockSurface.qml` fix is upstream in `duxlabs-dev/dux-shell#4727`).
7. **Wallpapers & fonts**:
   - Place wallpapers inside `~/Pictures/Wallpapers` and press `SUPER + Shift + B` to sync `awww`, `DMS`, and `Matugen` colors.
   - `SF Pro Text` / `SF Mono` are proprietary and not bundled; swap for `Inter` / `JetBrainsMono Nerd Font` if unavailable.
