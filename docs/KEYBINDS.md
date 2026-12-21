# Keybindings & Touchpad Gestures

`SUPER` (Windows/Meta key) is the main modifier (`mainMod = "SUPER"`).

## Apps & Shell (DMS)

| Keybinding | Action |
| :--- | :--- |
| `SUPER` (on release) | App launcher (`dms ipc call spotlight toggle`) |
| `SUPER + T` | Terminal (`ghostty`) |
| `SUPER + E` | File manager (`dolphin`) |
| `SUPER + W` | Browser (`zen-browser`) |
| `SUPER + Shift + W` | Browser (private window) |
| `SUPER + M` | Music app (configurable in `hyprland.lua`) |
| `SUPER + V` | Clipboard history (`dms ipc call clipboard toggle`) |
| `SUPER + L` | Lock screen (`dms ipc call lock lock`) |
| `SUPER + Shift + B` | Wallpaper / Theme picker (`quickshell` / `wofi`) |
| `SUPER + Escape` | Process list (`dms ipc call processlist toggle`) |
| `Ctrl + Shift + Escape` | Terminal system monitor (`ghostty -e btop`) |

## Screenshots, Annotation & Capture

| Keybinding | Action |
| :--- | :--- |
| `Print` | Screenshot directly into annotate mode (`--hud off --annotate`) |
| `Shift + Print` | Fullscreen screenshot |
| `SUPER + Print` | Active window screenshot |
| `SUPER + Alt + A` | Toggle annotation overlay (`dms ipc call annotate toggle`) |
| `SUPER + Shift + Print` | OCR capture (`tesseract` -> clipboard) |
| `SUPER + R` | Quick capture (`quickCapture` plugin) |

## Windows & Workspaces

| Keybinding | Action |
| :--- | :--- |
| `SUPER + Q` / `Alt + F4` | Close active window; open power menu if no window is focused |
| `Ctrl + Alt + Delete` | Fullscreen power menu |
| `SUPER + Ctrl + Escape` / `SUPER + Shift + Q` | Force-kill selected window (`hyprctl kill`) |
| `SUPER + F` | Toggle fullscreen |
| `SUPER + A` | Toggle floating window |
| `SUPER + Shift + A` | Toggle maximized |
| `SUPER + Y` | Pin window |
| `SUPER + J` | Toggle split direction (`togglesplit`) |
| `SUPER + Z` | Send window to / pull window from special workspace (scratchpad) |
| `SUPER + Backspace` | Toggle special workspace (scratchpad) |
| `SUPER + Arrow Keys` | Move focus |
| `SUPER + Shift + Arrow Keys` | Move window to another monitor |
| `SUPER + Left Click (drag)` | Drag window across workspaces |

> **Workspace compaction:** `hyprland.lua` listens to `workspace.removed` and shifts occupied workspaces down gap-free (`1, 2, 4` → `1, 2, 3`) while preserving the active empty workspace.

## Touchpad Gestures

| Gesture | Action |
| :--- | :--- |
| 4-finger horizontal swipe | Switch workspace |
| 3-finger swipe down | Close window |
| 3-finger swipe up | Fullscreen |
| 3-finger swipe left | Toggle floating |
