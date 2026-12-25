# Keybindings & Touchpad Gestures

`SUPER` (Windows/Meta key) is the main modifier (`mainMod = "SUPER"`).
On Turkish Q (`kb_layout = "tr"`), physical `I` sends `idotless`, so Color Picker is bound via `code:31`.

## Apps & Shell (DMS)

| Keybinding | Action |
| :--- | :--- |
| `SUPER` (on release) | App launcher (`dms ipc call spotlight toggle`) |
| `SUPER + T` | Terminal (`ghostty`) |
| `SUPER + E` | File manager (`dolphin`) |
| `SUPER + W` | Browser (`zen-browser`) |
| `SUPER + Shift + W` | Browser (private window) |
| `SUPER + H` | Secondary browser (`helium-browser`) |
| `SUPER + M` | Music app (`appimage-ytm-rs`) |
| `SUPER + V` | Clipboard history (`dms ipc call clipboard toggle`) |
| `SUPER + .` | Emoji picker (`dms ipc call spotlight toggleQuery ":e "`) |
| `SUPER + B` | Wallpaper / Theme picker (`quickshell` slanted picker with `Random` & `Advanced` Wallpaper Hub) |
| `SUPER + Shift + B` | Random wallpaper with `awww` transition (`dms ipc call wallpaperHub random`) |
| `SUPER + Ctrl + B` | Previous wallpaper / undo (`dms ipc call wallpaperHub prev`) |
| `SUPER + U` | Drop Shelf — top-center drag & drop file shelf (`dms ipc call dropShelf toggle`) |
| `SUPER + X` | Workspace Overview — active workspaces only (`dms ipc call hypr toggleOverview`) |
| `SUPER + K` | Keybinds cheatsheet (`dms ipc call keybinds toggleWithPath hyprland ~/.config/hypr/dms-cheatsheet`) |
| `SUPER + N` | Night Light toggle |
| `SUPER + O` | Cycle power profile (`dms ipc call powerprofile cycle`) |
| `SUPER + L` | Lock screen (`dms ipc call lock lock`) |
| `SUPER + Escape` | Process list (`dms ipc call processlist toggle`) |
| `Ctrl + Shift + Escape` | Terminal system monitor (`ghostty -e btop`) |
| `Ctrl + Alt + Delete` | Fullscreen power menu |

## Screenshots, Annotation & Capture

| Keybinding | Action |
| :--- | :--- |
| `Print` | Screenshot directly into annotate mode (`--hud off --annotate`) |
| `Shift + Print` | Fullscreen screenshot |
| `SUPER + Print` | Active window screenshot |
| `SUPER + Shift + Print` | OCR capture (`tesseract` → clipboard) |
| `SUPER + D` | Toggle annotation / draw overlay (`dms ipc call annotate toggle`) |
| `SUPER + R` | Quick capture (`quickCapture` plugin) |
| `SUPER + I` (`code:31`) | Color picker (DMS) |

## Windows & Layout

| Keybinding | Action |
| :--- | :--- |
| `SUPER + Q` / `Alt + F4` | Close active window; open power menu if no window is focused |
| `SUPER + Shift + Q` / `SUPER + Ctrl + Escape` | Force-kill selected window (`hyprctl kill`) |
| `SUPER + F` | Toggle fullscreen (hides top bar) |
| `SUPER + G` | Toggle maximize (keeps top bar) |
| `SUPER + A` | Toggle floating window |
| `SUPER + C` | Floating → center window; Tiled → toggle pseudotile |
| `SUPER + P` | Pin window |
| `SUPER + S` | `dwindle`: toggle split / `master`: cycle orientation |
| `SUPER + Y` | Toggle layout (`dwindle` ↔ `master`) |
| `SUPER + Z` | Send window to / pull window from special workspace (scratchpad) |
| `SUPER + Backspace` | Toggle special workspace (scratchpad) |
| `SUPER + Arrow Keys` | Move focus |
| `SUPER + Shift + Arrow Keys` | Move window by direction |
| `SUPER + Left Click (drag)` | Drag window across workspaces |

> **Workspace compaction:** `hyprland.lua` listens to `workspace.removed` and shifts occupied workspaces down gap-free (`1, 2, 4` → `1, 2, 3`) while preserving the active empty workspace.
> **Originating workspace launches:** `SessionService.qml` captures the focused workspace ID at launch time so slow apps open where you launched them (`hl.dsp.exec_cmd(..., { workspace = "<id> silent" })`).

## Touchpad Gestures

| Gesture | Action |
| :--- | :--- |
| 4-finger horizontal swipe | Switch workspace |
| 3-finger swipe down | Close window |
| 3-finger swipe up | Fullscreen |
| 3-finger swipe left | Toggle floating |
