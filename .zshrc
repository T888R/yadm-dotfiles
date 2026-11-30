[ -f "$HOME/.local/share/zap/zap.zsh" ] && source "$HOME/.local/share/zap/zap.zsh"
#!/bin/sh

#history
HISTFILE=/.zsh_history

# source
plug "$HOME/.config/zsh/aliases.zsh"
plug "$HOME/.config/zsh/exports.zsh"
plug "$HOME/.config/zsh/starship.zsh"
plug "$HOME/.config/zsh/conda.zsh"

# plugins
plug "zsh-users/zsh-autosuggestions"
plug "zsh-users/zsh-syntax-highlighting"
plug "zsh-users/zsh-completions"
plug "zap-zsh/supercharge"
plug "zap-zsh/vim"
plug "zap-zsh/exa"
plug "lukechilds/zsh-nvm"

# Generated for envman. Do not edit.
[ -s "$HOME/.config/envman/load.sh" ] && source "$HOME/.config/envman/load.sh"

export PATH=$PATH:$HOME/go/bin

export PATH=$PATH:$HOME/.local/bin

export PATH=$PATH:$HOME/.dotnet/tools

export TERMINAL="ghostty"

alias air='~/go/bin/air'

alias vim="/bin/nvim"

eval "$(starship init zsh)"
eval "$(zoxide init zsh)"

. "$HOME/.local/share/../bin/env"

# pnpm
export PNPM_HOME="/home/t8/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac
# pnpm end
. "/home/t8/.deno/env"

# Disabled 2026-10-22: Docker Desktop runs containers inside its own VM, which
# breaks Containerlab's binding to real host interfaces. Using native
# docker.service + the "default" context instead. Re-enable only for Desktop.
# export DOCKER_HOST=unix://$HOME/.docker/desktop/docker.sock
