# nvim with this repo's config, live: Nix provides nvim and the tools the config
# shells out to, while lazy.nvim and Mason still manage plugins and language
# servers (the config only sets up servers Mason installed).
{ inputs }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.nvim;
in
{
  options.dotfiles.nvim.enable = lib.mkEnableOption "nvim with this repo's config, live";

  config = lib.mkIf cfg.enable {
    programs.neovim = {
      enable = true;
      # Held at 0.11 for lazy-lock.json's plugin pins (flake.nix).
      # 0.11 ships `nvim.desktop`, but the current wrapper deletes 0.12's
      # `org.neovim.nvim.desktop` and fails when it's missing: rename it to match.
      # macOS builds install no desktop file, so there's nothing to rename.
      package =
        inputs.nixpkgs-nvim.legacyPackages.${pkgs.stdenv.hostPlatform.system}.neovim-unwrapped.overrideAttrs
          (old: {
            postInstall = (old.postInstall or "") + ''
              if [ -e $out/share/applications/nvim.desktop ]; then
                mv $out/share/applications/nvim.desktop $out/share/applications/org.neovim.nvim.desktop
              fi
            '';
          });
      # ~/.config/nvim is a live link: load home-manager's generated init from the
      # wrapper instead of writing it there.
      sideloadInitLua = true;
      # Appended to nvim's PATH, so a system copy wins where there is one:
      # lazy.nvim clones with git; treesitter parsers and telescope-fzf-native
      # compile (cc, make); Mason installs servers with node, python and unzip;
      # markdown-preview.nvim builds with yarn.
      extraPackages = with pkgs; [
        curl
        git
        gnumake
        gnutar
        gzip
        nodejs
        python3
        stdenv.cc
        unzip
        wget
        yarn
      ];
    };

    xdg.configFile.nvim.source = config.lib.dotfiles.live ".config/nvim";
  };
}
