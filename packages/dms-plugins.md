# DMS (DankMaterialShell) Plugins

`config/dms/plugins.lock.json` pins the installed registry plugins by repo and commit. Personal `plugin_settings.json` is intentionally **excluded**.

## Local / Custom Plugins (tracked directly in `config/dms/plugins/`)

| Plugin | Source | Description |
| :--- | :--- | :--- |
| `acerSenseLocal` | Local fork of `Dhruv1249/dms-acer-sense` | Acer Nitro AN515-46 thermal/fan/GPU control (Material 3 single-page UI, collapsible Advanced section, two-way `PowerProfileWatcher` sync, D3cold-safe reads, `Force sleep dGPU`, unsupported profile filtering) |
| `dropShelf` | Local custom daemon plugin | macOS Yoink/Dropover-inspired top-center drag-and-drop file shelf (`Super + U`) with thumbnails, drag-out, `wl-copy` URI copy, and persistence |
| `wallpaperHub` | Local custom daemon plugin | Unified Material 3 Expressive wallpaper manager (`Gallery`, `Workspaces` static pin & category pool per workspace, compact `Settings` with `awww` transitions, dynamic Matugen seed color sync, global auto-cycle, pause on battery, and history undo) |

## Registry Plugins (`config/dms/plugins.lock.json`)

| Plugin | Source | Description |
| :--- | :--- | :--- |
| `bongoCat` | `hthienloc/dms-plugins` | Animated Bongo Cat widget for the top bar |
| `calculator` | `rochacbruno/DankCalculator` | Quick calculator plugin |
| `cast` | `Conava/dux-plugins` | Screen casting plugin |
| `cavaVisualizer` | `ernestowgg/cava-visualizer` | Cava audio visualizer widget |
| `dankKDEConnect` | `duxlabs-dev/dux-plugins` | KDE Connect integration |
| `emojiLauncher` | `devnullvoid/dms-emoji-launcher` | Emoji picker |
| `fullscreenPowerMenu` | `JDKamalakar/DMS-Fullscreen_Power_Menu` | Fullscreen power menu |
| `mediaPlayer` | `bernardopg/mediaPlayer` | Media controls widget |
| `quickCapture` | `hthienloc/dms-plugins` | Quick screenshot / capture tool |
| `warpToggle` | `ahmed-mekky/dms-warp-toggle` | Cloudflare WARP quick toggle *(optional)* |

> **Note:** `acerSenseLocal` and `warpToggle` are hardware/preference-specific. Disable or skip them on other machines if not needed.
> For `acerSenseLocal`'s `Force sleep dGPU` action, install its helper:
> ```bash
> sudo install -m 755 ~/.config/dms/plugins/acerSenseLocal/helper/acer-ctl /usr/local/bin/acer-ctl
> ```
>
> To update registry plugins:
> ```bash
> ~/.config/dms/update-registry-plugins.sh
> ```
