# mise: per-directory tool versions from .tool-versions or mise.toml (replaces
# asdf); puts them on PATH on cd, without shims.
if (( $+commands[mise] )); then
  eval "$(mise activate zsh)"
fi
