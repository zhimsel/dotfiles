# Live config: links in ~ that point into a checkout of this repo rather than the
# Nix store, so an edit applies at once, without a rebuild; committing it makes it
# official. Modules link a path with `config.lib.dotfiles.live ".config/nvim"`.
{ config, lib, ... }:
let
  cfg = config.dotfiles;
in
{
  options.dotfiles.checkout = lib.mkOption {
    type = lib.types.str;
    default = "${config.home.homeDirectory}/dev/dotfiles";
    description = ''
      Absolute path of the checkout of this repo that live links point at.
      Point it at a worktree to try a branch. The links are absolute paths, so they
      also work from a throwaway HOME.
    '';
  };

  config.lib.dotfiles.live = path: config.lib.file.mkOutOfStoreSymlink "${cfg.checkout}/${path}";
}
