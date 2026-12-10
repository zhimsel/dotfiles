# Plugins come from Nix: home-manager (dotfiles.zsh) writes where it put them,
# pinned with everything else, instead of zinit cloning each one's newest commit.
# Without that file (a host without home-manager) the shell runs without them.
typeset -gA zsh_plugins
[[ -r "${ZSH_DATA_DIR}/nix-plugins.zsh" ]] && source "${ZSH_DATA_DIR}/nix-plugins.zsh"

# Load a plugin by name, if this host has it; the rc files call it where each
# plugin's load order requires (e.g. after compinit).
plugin() {
  [[ -n ${zsh_plugins[$1]} ]] && source "${zsh_plugins[$1]}"
}
