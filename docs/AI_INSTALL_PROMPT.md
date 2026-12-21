# AI Agent Installation Prompt

After cloning this repository, paste the prompt below into your AI coding agent (Antigravity, Claude Code, Codex, Cursor, OpenCode, etc.). It guides the agent to inspect your machine first and safely adapt hardware-specific settings.

---

```text
Help me safely install this dotfiles repository on my Linux system.

Rules:
1. Do not run commands blindly. First inspect the repo layout (`README.md`, `docs/SETUP_NOTES.md`, `install.sh`, `packages/*.txt`).
2. Check my environment: distro/package manager, current WM/Wayland session, GPU setup (single vs hybrid AMD+NVIDIA), displays (`hyprctl monitors` or DRM info), keyboard layout, and existing files under `~/.config` and `~/.local/share`.
3. NEVER overwrite existing config files without backing them up first.
4. List the packages to install (`packages/core.txt` and optional `packages/optional.txt`) and ask for my approval; ask separately about optional items (OCR, gaming/gamemode, AirPods/LibrePods helpers, `ntfy` battery listener, backup apps, WARP toggle, etc.).
5. Adapt the following machine-specific settings to my system and summarize every change:
   - `config/hypr/hyprland.lua` and `config/hypr/dms/outputs.lua`: monitor name/resolution/Hz (`eDP-1`), `kb_layout` / `kb_variant`, `hl.device` blocks, default terminal (`ghostty`), browser, and music app.
   - `config/uwsm/env-hyprland`: `AQ_DRM_DEVICES` (only set this on hybrid GPU setups after checking `/dev/dri/by-path`).
   - `config/ghostty/config.ghostty`, `config/alacritty/alacritty.toml`, `config/gtk-3.0/settings.ini`, `config/gtk-4.0/settings.ini`, `home/.gtkrc-2.0`: if `SF Mono` / `SF Pro Text` are missing, suggest `JetBrainsMono Nerd Font` / `Inter` / `Noto Sans`.
   - `local-share/dms-shell-override/`: confirm whether I want the 8 DMS QML overrides installed (or pass `--no-dms-overrides`).
   - `config/kdeglobals.snippet`: merge `TerminalApplication=ghostty` and `TerminalService=com.mitchellh.ghostty.desktop` under `[General]` in `~/.config/kdeglobals`.
   - `config/dms/plugins.lock.json`: ask whether I want optional plugins such as `acerSensePro` and `warpToggle`.
   - If I want `apple-ntfy-listen.service`, ask me to create `~/.config/apple-ntfy.env` with my private `APPLE_NTFY_TOPIC` (never commit it) and pass `--with-ntfy-service`.
6. Run `./install.sh --dry-run` first, wait for my confirmation, then run the installation.
7. When finished, report remaining manual steps (adding wallpapers, running `wallpaper-set`, `hyprctl reload`, or re-logging in) and the backup directory path.
```
