
export LANG=C.UTF-8
export TERM=xterm-256color
export EDITOR=nano
export VISUAL=nano
export GOPATH="$HOME/go"
export BUN_INSTALL="$HOME/.bun"

export HOMEBREW_NO_ANALYTICS=1
export GRAFT_NO_GITIGNORE=1

[[ -r "$HOME/.cargo/env" ]] && source "$HOME/.cargo/env"

typeset -U path
path=(
  "$HOME/.local/bin"
  "$HOME/bin"
  "$HOME/.npm/bin"
  /usr/local/sbin
  "$HOME/.cargo/bin"
  "$HOME/.opencode/bin"
  "$BUN_INSTALL/bin"
  "$HOME/.rd/bin"
  $path
  /usr/local/go/bin
  "$GOPATH/bin"
)

[[ -r "$HOME/.config/laravel-cli/env.sh" ]] && source "$HOME/.config/laravel-cli/env.sh"
[[ -r "$HOME/.zshenv.local" ]] && source "$HOME/.zshenv.local"
