# .zshrc: runs for every interactive shell; prompt, plugins, aliases, functions

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Prompt theme (settings in ~/.p10k.zsh)
source $HOMEBREW_PREFIX/share/powerlevel10k/powerlevel10k.zsh-theme
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# Inline suggestions from history while typing
source $HOMEBREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh

# Node version manager
export NVM_DIR="$HOME/.nvm"
[[ -s "$NVM_DIR/nvm.sh" ]] && source "$NVM_DIR/nvm.sh"
[[ -s "$NVM_DIR/bash_completion" ]] && source "$NVM_DIR/bash_completion"

# brew install/uninstall also add/remove the package in the Brewfile
# (new entries go at the end of their brew or cask section)
brew() {
  command brew "$@" || return
  local cmd=$1 name kind file=$HOMEBREW_BUNDLE_FILE
  shift
  for name in "$@"; do
    [[ $name == -* ]] && continue # skip flags like --cask
    case $cmd in
      install)
        kind=brew
        command brew list --cask "$name" &>/dev/null && kind=cask
        grep -q "^$kind \"$name\"" "$file" && continue # already listed
        # copy the file, adding the new line after the last line of its kind
        awk -v kind="$kind \"" -v new="$kind \"$name\"" '
          { line[NR] = $0; if (index($0, kind) == 1) last = NR }
          END { for (i = 1; i <= NR; i++) { print line[i]; if (i == last) print new }
                if (!last) print new }
        ' "$file" > "$file.tmp" && mv "$file.tmp" "$file"
        echo "Brewfile: added $kind \"$name\"" ;;
      uninstall|remove|rm)
        grep -qE "^(brew|cask) \"$name\"" "$file" || continue
        command brew bundle remove "$name" >/dev/null && echo "Brewfile: removed \"$name\"" ;;
    esac
  done
}

# Cmd-Z (iTerm sends Ctrl-_) undoes edits on the command line
bindkey "^_" undo

# Aliases
alias ls='ls -a --color'
alias la='ls -ls'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias gs='git status'
alias gb='git branch'
alias gc='git checkout'
alias gl='git log --oneline --decorate --color'
alias gd='git diff'
alias push='git push'
alias pull='git pull'

# Command highlighting (valid green, invalid red); must be sourced last
source $HOMEBREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
