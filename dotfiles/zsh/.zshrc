# Created by newuser for 5.9.2

ZINIT_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git"
source "$ZINIT_HOME/zinit.zsh"

HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=10000
setopt extended_history
setopt hist_expire_dups_first
setopt hist_ignore_dups
setopt hist_ignore_space
setopt hist_verify
setopt share_history

bindkey -v
KEYTIMEOUT=1

case "$OSTYPE" in
    darwin*)
        source /opt/homebrew/opt/fzf/shell/key-bindings.zsh
        ;;
    linux*)
        source /usr/share/fzf/shell/key-bindings.zsh
        ;;
esac

zinit snippet OMZL::git.zsh
zinit snippet OMZP::git
zinit ice compile'(pure|async).zsh' pick'async.zsh' src'pure.zsh'
zinit light sindresorhus/pure

zinit light zsh-users/zsh-completions
autoload -Uz compinit && compinit
zinit cdreplay -q
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' menu no

zinit light Aloxaf/fzf-tab

if command -v zoxide >/dev/null 2>&1; then
    eval "$(zoxide init zsh)"
fi

# Conda initialization
if (( $+commands[conda] )); then
    if __conda_setup="$(conda shell.zsh hook)"; then
        eval "$__conda_setup"
    fi
    unset __conda_setup
fi

zinit light zsh-users/zsh-autosuggestions
zinit light zsh-users/zsh-syntax-highlighting
