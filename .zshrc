# Source all rc files: this repo's rc.d, plus the rc.d that other home-manager
# layers fill (dotfiles.zsh.rc, outside this live tree). Ordered by file name
# across both, so a layer's file slots in by its number (e.g. after compinit).
rc_files=()
for zshrc in $ZSH_CONFIG_DIR/rc.d/**/*.zsh $ZSH_DATA_DIR/rc.d/*.zsh(N); do
  rc_files+=("${zshrc:t}:${zshrc}")
done
for zshrc in ${(o)rc_files}; do
  source "${zshrc#*:}"
done
unset rc_files zshrc
