# .zprofile: runs once per login shell (each new terminal tab on macOS)
# PATH and env only; prompt, plugins and aliases go in .zshrc

# Homebrew: adds it to PATH and sets HOMEBREW_PREFIX
eval "$(/opt/homebrew/bin/brew shellenv)"

# Brewfile used by `brew bundle` and the brew() sync function
export HOMEBREW_BUNDLE_FILE="$HOME/dotfiles/Brewfile"

# 1Password SSH agent, for tools that don't read ~/.ssh/config
export SSH_AUTH_SOCK="$HOME/Library/Group Containers/2BUA8C4S2c.com.1password/t/agent.sock"

 # ~/.local/bin: Claude Code and uv tools (e.g. beet)
export PATH="$PATH:$HOME/.local/bin"
