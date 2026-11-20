# Path to your oh-my-zsh installation.
# export ZSH="$HOME/.local/share/oh-my-zsh"
export ZSH="$HOME/.oh-my-zsh"
export ZSH_CUSTOM="$ZSH/custom"

export EDITOR="vim"
export VISUAL="vim"

bindkey -v

[[ $- != *i* ]] && return

# ----- brew autocompletions --------
if command -v brew >/dev/null 2>&1
then
  FPATH="$(brew --prefix)/share/zsh/site-functions:${FPATH}"

  autoload -Uz compinit
  compinit
fi

# ----- goenv ------
[[ -d "${HOME}/.goenv" ]] && export GOENV_ROOT="${HOME}/.goenv"
if [ ! -z "${GOENV_ROOT}" ]; then
  export PATH="${GOENV_ROOT}/bin:${PATH}"
  eval "$(goenv init -)"
  #export PATH="${GOENV_ROOT}/bin:${PATH}"
  #export PATH="${PATH}:${GOPATH}/bin"
fi

# ----- nvm ------
export NVM_DIR="$HOME/.nvm"
mkdir -p "$NVM_DIR"

# load nvm
if command -v brew >/dev/null 2>&1; then
  nvm_sh="$(brew --prefix nvm 2>/dev/null)/nvm.sh"
  [[ -s "$nvm_sh" ]] && source "$nvm_sh"
else
  [[ -s /usr/share/nvm/nvm.sh ]] && source /usr/share/nvm/nvm.sh
fi

# ----- Aliases ------

alias vim="nvim"

alias python="python3"
alias dc="docker compose"
alias dlogs="docker logs $1 -f --tail=10"
alias code="codium"
alias tmux="tmux -u"

alias grep="grep --color=auto"

alias openvpn-connect='"/Applications/OpenVPN Connect/OpenVPN Connect.app/Contents/MacOS/OpenVPN Connect"'

alias cp="cp -i"
alias mv='mv -i'
alias rm='rm -i'

alias gtree='git log --oneline --graph --all'

alias config='$(which git) --git-dir=$HOME/.cfg/.git --work-tree=$HOME'

CASE_SENSITIVE="false" # case-insensetive completions

plugins=(
  docker
  docker-compose
  git
  golang
  zsh-autosuggestions
  zsh-syntax-highlighting
  vi-mode
  z
)

bindkey -s ^f "tmux-sessionizer\n"
bindkey -s ^g "tmux-grep\n"
bindkey -s ^t "tmux-attach\n"
bindkey -s ^v "chtsh\n"

# vi-mode configuration
VI_MODE_RESET_PROMT_ON_MODE_CHANGE=false
VI_MODE_SET_CURSOR=true

source $ZSH/oh-my-zsh.sh

eval "$(starship init zsh)"
eval "$(rbenv init - zsh)"
eval "$(direnv hook zsh)"

# Add RVM to PATH for scripting. Make sure this is the last PATH variable change.
export PATH="$PATH:$HOME/.rvm/bin"


# pnpm
export PNPM_HOME="/Users/qwe/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac
# pnpm end
#
export PYENV_ROOT="$HOME/.pyenv"
[[ -d $PYENV_ROOT/bin ]] && export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init - zsh)"
