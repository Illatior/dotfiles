for _omz in "$HOME/.oh-my-zsh" "${XDG_DATA_HOME:-$HOME/.local/share}/oh-my-zsh"; do
  if [[ -d "$_omz/custom/plugins/zsh-autosuggestions" ]]; then
    export ZSH="$_omz"
    break
  fi
done
unset _omz
export ZSH="${ZSH:-$HOME/.oh-my-zsh}"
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

# load nvm: homebrew, then the system package, then a manual install
for nvm_sh in \
  "${HOMEBREW_PREFIX:-/opt/homebrew}/opt/nvm/nvm.sh" \
  /usr/share/nvm/nvm.sh \
  "$NVM_DIR/nvm.sh"; do
  if [[ -s "$nvm_sh" ]]; then
    source "$nvm_sh"
    break
  fi
done
unset nvm_sh

# ----- Aliases ------

alias vim="nvim"

alias python="python3"
alias dc="docker compose"
alias dlogs="docker logs $1 -f --tail=10"
if (( $+commands[codium] )); then alias code="codium"; fi
alias tmux="tmux -u"

alias grep="grep --color=auto"

if [[ -d "/Applications/OpenVPN Connect" ]]; then
  alias openvpn-connect='"/Applications/OpenVPN Connect/OpenVPN Connect.app/Contents/MacOS/OpenVPN Connect"'
fi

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

if [[ -n $REX_BLOCK && -z $TMUX ]]; then
  # In Rex (not tmux): Rex's project picker and session picker.
  # Switching sessions from the CLI needs Remote Control on in Rex's settings.
  bindkey -s ^f "rex do sessionizer\n"
  bindkey -s ^g "rex do session.switch\n"
else
  bindkey -s ^f "tmux-sessionizer\n"
  bindkey -s ^g "tmux-grep\n"
fi
bindkey -s ^t "tmux-attach\n"
bindkey -s ^v "chtsh\n"

# vi-mode configuration
VI_MODE_RESET_PROMT_ON_MODE_CHANGE=false
VI_MODE_SET_CURSOR=true

source $ZSH/oh-my-zsh.sh

if (( $+commands[starship] )); then eval "$(starship init zsh)"; fi
if (( $+commands[rbenv] )); then eval "$(rbenv init - zsh)"; fi
if (( $+commands[direnv] )); then eval "$(direnv hook zsh)"; fi

# Add RVM to PATH for scripting. Make sure this is the last PATH variable change.
if [[ -d "$HOME/.rvm/bin" ]]; then export PATH="$PATH:$HOME/.rvm/bin"; fi


# pnpm (its default home differs per OS)
if [[ "$OSTYPE" == darwin* ]]; then
  export PNPM_HOME="$HOME/Library/pnpm"
else
  export PNPM_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/pnpm"
fi
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac
# pnpm end

export PYENV_ROOT="$HOME/.pyenv"
[[ -d $PYENV_ROOT/bin ]] && export PATH="$PYENV_ROOT/bin:$PATH"
if (( $+commands[pyenv] )); then eval "$(pyenv init - zsh)"; fi
