# Command-line tools this config expects on every workstation, and its stable
# configs. Those are copied from this repo into the Nix store, not live: edit,
# commit, rebuild. Configs the programs rewrite themselves (htop, k9s) and ~/bin
# stay live.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.cli;
  live = config.lib.dotfiles.live;
in
{
  options.dotfiles.cli.enable = lib.mkEnableOption "the command-line tools and configs";

  config = lib.mkIf cfg.enable {
    home.packages =
      with pkgs;
      [
        # Files and text
        _7zz
        fd
        jq
        ncdu
        ripgrep
        rsync
        rclone
        tree
        unzip
        wget
        yazi # on trial
        yq-go
        zip
        # Processes and the system
        btop
        glances
        htop
        screen
        tio
        # Network
        dnsutils
        nmap
        # Git and code
        gh
        git
        # Also for its zsh completion of recipe names: repos' dev shells (direnv)
        # bring their own just, but not its completion.
        just
        shellcheck
        tig
        uv
        # For repos with no version pin: mise puts a repo's pinned version first
        # on PATH, and a dev shell its own.
        awscli2
        go
        hcl2json
        open-policy-agent
        opentofu
        regal
        spacectl
        tflint
        # Linters and hooks
        actionlint
        markdownlint-cli2
        pre-commit
        yamllint
        # For Claude Code's skills and hook scripts; websockets for one
        # that talks to Home Assistant
        (python3.withPackages (ps: [ ps.websockets ]))
        nodejs
        # Claude Code's MCP servers
        mcp-nixos
        # Kubernetes
        k9s
        kubectl
        kubectx
        kubernetes-helm
      ]
      ++ lib.optionals stdenv.hostPlatform.isLinux [
        iftop
        iotop
        man-pages
        netcat-openbsd
        s-tui
        traceroute
        wl-clipboard # bin/yank on Wayland
      ]
      # GNU tools in place of macOS's BSD ones, so scripts and habits carry over.
      ++ lib.optionals stdenv.hostPlatform.isDarwin [
        coreutils
        findutils
        getopt
        gnugrep
        gnused
      ];

    programs.direnv = {
      enable = true;
      # Caches `use flake` devshells, so entering a dir doesn't re-evaluate.
      nix-direnv.enable = true;
    };

    home.file = {
      bin.source = live "bin";
      ".dir_colors".source = ../../.dir_colors;
    };
    xdg.configFile = {
      "git/config".source = ../../.config/git/config;
      "git/ignore".source = ../../.config/git/ignore;
      "tmux/tmux.conf".source = ../../.config/tmux/tmux.conf;
      "tig/config".source = ../../.config/tig/config;
      # direnv/lib/ is home-manager's (nix-direnv), so only the rc file.
      "direnv/direnvrc".source = ../../.config/direnv/direnvrc;
      flake8.source = ../../.config/flake8;
      htop.source = live ".config/htop";
      k9s.source = live ".config/k9s";
    };
  };
}
