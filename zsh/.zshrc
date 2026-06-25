# Load secrets (tokens — not tracked in git)
[[ -f ~/.secrets.zsh ]] && source ~/.secrets.zsh

# Homebrew (macOS) — detect prefix across Apple Silicon and Intel.
# `brew shellenv` exports HOMEBREW_PREFIX and updates PATH/MANPATH/INFOPATH.
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

# Node — NVM (Homebrew nvm on macOS, or git-cloned ~/.nvm on Linux)
export NVM_DIR="$HOME/.nvm"
if [ -s "$HOMEBREW_PREFIX/opt/nvm/nvm.sh" ]; then
  \. "$HOMEBREW_PREFIX/opt/nvm/nvm.sh"
elif [ -s "$NVM_DIR/nvm.sh" ]; then
  \. "$NVM_DIR/nvm.sh"
fi
[ -s "$HOMEBREW_PREFIX/opt/nvm/etc/bash_completion.d/nvm" ] && \. "$HOMEBREW_PREFIX/opt/nvm/etc/bash_completion.d/nvm"

# Oh-My-Zsh
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME=""

plugins=(
  git
  zsh-autosuggestions
  zsh-syntax-highlighting
)

source $ZSH/oh-my-zsh.sh

export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/bin:$PATH"

# asdf — runtime version manager
export ASDF_DATA_DIR="$HOME/.asdf"
if [ -s "$HOME/.asdf/asdf.sh" ]; then
  . "$HOME/.asdf/asdf.sh"                      # classic asdf (git-cloned, ≤0.15)
else
  export PATH="${ASDF_DATA_DIR}/shims:$PATH"   # asdf 0.16+ (Homebrew Go binary)
fi

# Starship prompt
eval "$(starship init zsh)"

# AWS — credentials come from aws-vault (Keychain), never stored on disk
function aws-role() {
    unset AWS_VAULT AWS_DEFAULT_REGION AWS_REGION AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_SECURITY_TOKEN AWS_SESSION_EXPIRATION AWS_PROFILE
    eval $(aws-vault exec $1 -- env | grep AWS_ | sed 's/^/export /g')
}
alias aws-dev='aws-role dev && kubectx dev-eks'
alias aws-pro='aws-role pro && kubectx prod-eks'
alias aws-root='aws-role rot'

# macOS-only GUI launcher
if [[ "$(uname -s)" == "Darwin" ]]; then
  alias lens='open /Applications/Freelens.app'
fi

export GPG_TTY=$(tty)

# socket.dev supply chain protection
alias npm="socket npm --no-banner --no-spinner"
alias npx="socket npx --no-banner --no-spinner"
