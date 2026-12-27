#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
DRY_RUN=0
USE_SYMLINK=1
INSTALL_SHELL=1
INSTALL_DMS_OVERRIDES=1
INSTALL_SYSTEMD=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Options:
  --dry-run            Preview changes without modifying anything
  --copy               Copy files instead of creating symlinks
  --no-shell           Skip home/.zshrc and home/.gtkrc-2.0
  --no-dms-overrides   Skip local-share/dms-shell-override/ QML files
  --with-ntfy-service  Also link apple-ntfy-listen.service (optional)
  -h, --help           Show this help message

Note: Existing files are automatically backed up to ~/.dotfiles-backup-<timestamp>/
      before being replaced.
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --dry-run)           DRY_RUN=1 ;;
    --copy)              USE_SYMLINK=0 ;;
    --no-shell)          INSTALL_SHELL=0 ;;
    --no-dms-overrides)  INSTALL_DMS_OVERRIDES=0 ;;
    --with-ntfy-service) INSTALL_SYSTEMD=1 ;;
    -h|--help)           usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
  shift
done

run() {
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "[DRY-RUN] $*"
  else
    "$@"
  fi
}

link_item() {
  local src="$1"
  local dst="$2"
  if [ ! -e "$src" ]; then
    echo "Skipped (missing): $src"
    return
  fi

  if [ -e "$dst" ] || [ -L "$dst" ]; then
    local rel="${dst#$HOME/}"
    local bkp="$BACKUP_DIR/$rel"
    run mkdir -p "$(dirname "$bkp")"
    run mv "$dst" "$bkp"
    echo "Backed up: $dst -> $bkp"
  fi

  run mkdir -p "$(dirname "$dst")"
  if [ "$USE_SYMLINK" -eq 1 ]; then
    run ln -s "$src" "$dst"
    echo "Linked: $dst -> $src"
  else
    run cp -r "$src" "$dst"
    echo "Copied: $src -> $dst"
  fi
}

echo "=== Dotfiles Installer ==="
echo "Source : $REPO_DIR"
echo "Mode   : $([ "$USE_SYMLINK" -eq 1 ] && echo symlink || echo copy) $([ "$DRY_RUN" -eq 1 ] && echo '(dry-run)')"
echo ""

# ~/.config directories
CONFIG_DIRS=(
  alacritty
  btop
  cava
  fastfetch
  fontconfig
  ghostty
  gtk-3.0
  gtk-4.0
  hypr
  matugen
  qt6ct
  quickshell
  uwsm
)

for d in "${CONFIG_DIRS[@]}"; do
  link_item "$REPO_DIR/config/$d" "$HOME/.config/$d"
done

# DMS files (plugin_settings.json and monitors.json intentionally untouched)
for f in settings.json plugins.lock.json update-registry-plugins.sh; do
  link_item "$REPO_DIR/config/dms/$f" "$HOME/.config/dms/$f"
done

# DMS local plugins
for p in acerSenseLocal dropShelf wallpaperHub; do
  link_item "$REPO_DIR/config/dms/plugins/$p" "$HOME/.config/dms/plugins/$p"
done

# Single config files
for f in darklyrc gamemode.ini kservicemenurc mimeapps.list topgrade.toml; do
  link_item "$REPO_DIR/config/$f" "$HOME/.config/$f"
done

# Desktop entries & Dolphin KIO service menu overrides
for f in com.mitchellh.ghostty.desktop dms-notepad.desktop; do
  link_item "$REPO_DIR/local-share/applications/$f" "$HOME/.local/share/applications/$f"
done
for f in com.mitchellh.ghostty.desktop share.desktop; do
  link_item "$REPO_DIR/local-share/kio/servicemenus/$f" "$HOME/.local/share/kio/servicemenus/$f"
done

# DMS QML overrides
if [ "$INSTALL_DMS_OVERRIDES" -eq 1 ] && [ -d "$REPO_DIR/local-share/dms-shell-override" ]; then
  while IFS= read -r -d '' src; do
    rel="${src#$REPO_DIR/local-share/dms-shell-override/}"
    link_item "$src" "$HOME/.local/share/dms-shell-override/$rel"
  done < <(find "$REPO_DIR/local-share/dms-shell-override" -type f -print0)
fi

# Helper scripts (~/.local/bin)
run mkdir -p "$HOME/.local/bin"
for s in "$REPO_DIR/scripts/"*; do
  [ -f "$s" ] || continue
  link_item "$s" "$HOME/.local/bin/$(basename "$s")"
done

# Dynamic cava accent sync service
link_item "$REPO_DIR/config/systemd/user/cava-accent.service" "$HOME/.config/systemd/user/cava-accent.service"

# Optional systemd user service (ntfy battery listener)
if [ "$INSTALL_SYSTEMD" -eq 1 ]; then
  link_item "$REPO_DIR/config/systemd/user/apple-ntfy-listen.service" "$HOME/.config/systemd/user/apple-ntfy-listen.service"
  echo "Tip: copy config/apple-ntfy.env.example -> ~/.config/apple-ntfy.env, set APPLE_NTFY_TOPIC, then run:"
  echo "     systemctl --user enable --now apple-ntfy-listen.service"
fi

# Shell / GTK2 dotfiles
if [ "$INSTALL_SHELL" -eq 1 ]; then
  link_item "$REPO_DIR/home/.zshrc" "$HOME/.zshrc"
  link_item "$REPO_DIR/home/.gtkrc-2.0" "$HOME/.gtkrc-2.0"
fi

# Zen Browser userChrome.css & curated user.js (if a default release profile exists)
if [ -d "$REPO_DIR/config/zen" ] && [ -d "$HOME/.zen" ]; then
  for profile in "$HOME/.zen/"*.Default\ \(release\); do
    [ -d "$profile" ] || continue
    [ -f "$REPO_DIR/config/zen/userChrome.css" ] && link_item "$REPO_DIR/config/zen/userChrome.css" "$profile/chrome/userChrome.css"
    [ -f "$REPO_DIR/config/zen/user.js" ] && link_item "$REPO_DIR/config/zen/user.js" "$profile/user.js"
    break
  done
fi

echo ""
if [ "$DRY_RUN" -eq 1 ]; then
  echo "Dry-run complete. Run './install.sh' to apply."
else
  echo "Installation complete!"
  [ -d "$BACKUP_DIR" ] && echo "Previous files backed up to: $BACKUP_DIR"
  echo "Next steps:"
  echo "  1. Merge config/kdeglobals.snippet into ~/.config/kdeglobals under [General]."
  echo "  2. Review monitor, keyboard, and GPU settings in docs/SETUP_NOTES.md."
  echo "  3. Add wallpapers to ~/Pictures/Wallpapers and press SUPER+B."
  echo "  4. Run 'hyprctl reload' (or log out and back in)."
fi
