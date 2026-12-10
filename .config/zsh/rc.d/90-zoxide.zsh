# zoxide (on trial): `z <part of a dir>` jumps to the best match among visited
# dirs. Its hook goes last, as zoxide asks.
if (( $+commands[zoxide] )); then
  eval "$(zoxide init zsh)"
fi
