# DMS (DankMaterialShell) Plugins

`config/dms/plugins.lock.json` pins the installed registry plugins by repo and commit. Personal `plugin_settings.json` is intentionally **excluded**.

| Plugin | Source | Description |
| :--- | :--- | :--- |
| `acerSensePro` | `Dhruv1249/dms-acer-sense` | Acer Nitro fan/performance control *(hardware-specific, optional)* |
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

> **Note:** `acerSensePro` and `warpToggle` are hardware/preference-specific. Disable or skip them on other machines if not needed.
>
> To update registry plugins:
> ```bash
> ~/.config/dms/update-registry-plugins.sh
> ```
