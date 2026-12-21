# Clean, portable Zsh configuration
# (Personal VPN / DPI / AirDrop shortcuts intentionally omitted)

# Powerlevel10k instant prompt
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# CachyOS Zsh defaults (if installed)
if [[ -r /usr/share/cachyos-zsh-config/cachyos-config.zsh ]]; then
  source /usr/share/cachyos-zsh-config/cachyos-config.zsh
elif [[ -r "$HOME/.config/cachyos-zsh-config.zsh" ]]; then
  source "$HOME/.config/cachyos-zsh-config.zsh"
fi

export LC_MESSAGES=C.UTF-8
export PATH="$HOME/.local/bin:$PATH"

# Powerlevel10k theme
if [[ -r /usr/share/zsh-theme-powerlevel10k/powerlevel10k.zsh-theme ]]; then
  source /usr/share/zsh-theme-powerlevel10k/powerlevel10k.zsh-theme
fi
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# Dynamic accent-synced fastfetch wrapper
if command -v ff-accent >/dev/null 2>&1; then
  alias fastfetch="ff-accent"
fi
