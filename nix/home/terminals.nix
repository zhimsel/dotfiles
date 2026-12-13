# Terminal emulators on trial (Ghostty, kitty, Alacritty), configured alike from one
# palette and font so the comparison is about the terminals themselves; Konsole keeps
# the old randir's profiles until the trial picks a winner.
# Palette: base16 Solar Flare, as Konsole and iTerm2 used, with base16's own ANSI 7
# (base05, Konsole's choice; iTerm2's near-white base06 was considered, Zach
# 2026-12-09). Programs drawing white on a color (tig) are themed per program.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.terminals;

  base = {
    "00" = "18262f";
    "01" = "222e38";
    "02" = "586875";
    "03" = "667581";
    "04" = "85939e";
    "05" = "a6afb8";
    "06" = "e8e9ed";
    "07" = "f5f7fa";
    "08" = "ef5253";
    "09" = "e66b2b";
    "0A" = "e4b51c";
    "0B" = "7cc844";
    "0C" = "52cbb0";
    "0D" = "33b5e1";
    "0E" = "a363d5";
    "0F" = "d73c9a";
  };
  # vim-anywhere's Konsole profile, so its window stands out.
  eighties = {
    "00" = "2d2d2d";
    "01" = "393939";
    "02" = "515151";
    "03" = "747369";
    "04" = "a09f93";
    "05" = "d3d0c8";
    "06" = "e8e6df";
    "07" = "f2f0ec";
    "08" = "f2777a";
    "09" = "f99157";
    "0A" = "ffcc66";
    "0B" = "99cc99";
    "0C" = "66cccc";
    "0D" = "6699cc";
    "0E" = "cc99cc";
    "0F" = "d27b53";
  };
  # ANSI 0-15 (base16-shell's mapping).
  ansiOf =
    b:
    map (n: b.${n}) [
      "00"
      "08"
      "0B"
      "0A"
      "0D"
      "0E"
      "0C"
      "05"
      "03"
      "08"
      "0B"
      "0A"
      "0D"
      "0E"
      "0C"
      "07"
    ];
  ansi = ansiOf base;
  hex = c: "#${c}";

  # A Konsole .colorscheme from a base16 palette, mapped like the others.
  konsoleScheme =
    name: b:
    let
      rgb =
        c:
        lib.concatMapStringsSep "," (i: toString (lib.fromHexString (builtins.substring i 2 c))) [
          0
          2
          4
        ];
      a = ansiOf b;
      color = section: c: lib.nameValuePair section { Color = rgb c; };
    in
    lib.listToAttrs (
      [
        (color "Background" b."00")
        (color "BackgroundIntense" b."03")
        (color "Foreground" b."05")
        (color "ForegroundIntense" b."07")
      ]
      ++ lib.genList (i: color "Color${toString i}" (lib.elemAt a i)) 8
      ++ lib.genList (i: color "Color${toString i}Intense" (lib.elemAt a (i + 8))) 8
    )
    // {
      General = {
        Description = name;
        Opacity = 1;
      };
    };
  font = {
    family = "RobotoMono Nerd Font Mono";
    size = 12;
  };
in
{
  options.dotfiles.terminals = {
    ghostty.enable = lib.mkEnableOption "Ghostty";
    kitty.enable = lib.mkEnableOption "kitty";
    alacritty.enable = lib.mkEnableOption "Alacritty";
    konsole.enable = lib.mkEnableOption ''
      Konsole's profiles from the old randir (zsh, tmux, vim-anywhere), with the
      trial's palette and font. Needs plasma-manager (dotfiles.plasma)'';
  };

  config = lib.mkMerge [
    (lib.mkIf (cfg.ghostty.enable || cfg.kitty.enable || cfg.alacritty.enable || cfg.konsole.enable) {
      home.packages = [ pkgs.nerd-fonts.roboto-mono ];
      fonts.fontconfig.enable = true;
    })

    (lib.mkIf cfg.ghostty.enable {
      programs.ghostty = {
        enable = true;
        package = if pkgs.stdenv.hostPlatform.isDarwin then pkgs.ghostty-bin else pkgs.ghostty;
        settings = {
          font-family = font.family;
          font-size = font.size;
          background = base."00";
          foreground = base."05";
          cursor-color = base."05";
          selection-background = base."02";
          selection-foreground = base."05";
          palette = lib.imap0 (i: c: "${toString i}=${hex c}") ansi;
        };
      };
    })

    (lib.mkIf cfg.kitty.enable {
      programs.kitty = {
        enable = true;
        font = {
          name = font.family;
          inherit (font) size;
        };
        settings = {
          background = hex base."00";
          foreground = hex base."05";
          cursor = hex base."05";
          selection_background = hex base."02";
          selection_foreground = hex base."05";
        }
        // lib.listToAttrs (lib.imap0 (i: c: lib.nameValuePair "color${toString i}" (hex c)) ansi);
      };
    })

    (lib.mkIf cfg.alacritty.enable {
      programs.alacritty = {
        enable = true;
        settings = {
          font = {
            normal.family = font.family;
            inherit (font) size;
          };
          colors =
            let
              names = [
                "black"
                "red"
                "green"
                "yellow"
                "blue"
                "magenta"
                "cyan"
                "white"
              ];
              group =
                offset:
                lib.listToAttrs (lib.imap0 (i: n: lib.nameValuePair n (hex (lib.elemAt ansi (i + offset)))) names);
            in
            {
              primary = {
                background = hex base."00";
                foreground = hex base."05";
              };
              selection = {
                background = hex base."02";
                text = hex base."05";
              };
              normal = group 0;
              bright = group 8;
            };
        };
      };
    })

    (lib.mkIf cfg.konsole.enable {
      # Text files open in nvim in the vim-anywhere profile's window (Zach).
      xdg.desktopEntries.nvim-konsole = {
        name = "Neovim (Konsole)";
        exec = "konsole --profile vim-anywhere -e nvim %F";
        icon = "nvim";
        mimeType = [
          "text/plain"
          "text/markdown"
        ];
        noDisplay = true;
      };
      xdg.mimeApps.defaultApplications = lib.genAttrs [ "text/plain" "text/markdown" ] (
        _: "nvim-konsole.desktop"
      );

      programs.konsole =
        let
          common = {
            colorScheme = "base16-solar-flare";
            font = {
              name = font.family;
              inherit (font) size;
            };
            extraConfig = {
              Appearance = {
                BoldIntense = true;
                UseFontLineChararacters = true;
              };
              General = {
                LocalTabTitleFormat = "%w";
                RemoteTabTitleFormat = "%H: %w";
                TerminalColumns = 120;
                TerminalRows = 45;
              };
              "Interaction Options" = {
                AutoCopySelectedText = true;
                CopyTextAsHTML = false;
                MouseWheelZoomEnabled = false;
              };
              Scrolling = {
                HistoryMode = 2; # unlimited
                ScrollBarPosition = 2; # hidden
                HighlightScrolledLines = false;
              };
              "Terminal Features" = {
                FlowControlEnabled = false;
                UrlHintsModifiers = 67108864; # Ctrl
              };
            };
          };
          zsh = lib.getExe pkgs.zsh;
        in
        {
          enable = true;
          defaultProfile = "zsh";
          # konsolerc, as on the old randir (its hidden menubar left out, Zach).
          extraConfig.KonsoleWindow = {
            RememberWindowSize = false;
            ShowWindowTitleOnTitleBar = true;
          };
          customColorSchemes = {
            base16-solar-flare = konsoleScheme "base16-solar-flare" base;
            base16-eighties = konsoleScheme "base16-eighties" eighties;
          };
          profiles = {
            zsh = lib.recursiveUpdate common {
              command = zsh;
              extraConfig.General.Environment = "TERM=konsole-256color,COLORTERM=truecolor";
            };
            tmux = lib.recursiveUpdate common {
              command = "${zsh} -c 'tmux -u'";
              extraConfig.General.Environment = "TERM=xterm-256color,COLORTERM=truecolor";
            };
            vim-anywhere = lib.recursiveUpdate common {
              colorScheme = "base16-eighties";
              command = ''nvim -c "setlocal buftype=nowrite noswapfile"'';
              extraConfig = {
                "Cursor Options".CursorShape = 2; # underline
                General = {
                  Directory = "${config.home.homeDirectory}/Desktop";
                  StartInCurrentSessionDir = false;
                  LocalTabTitleFormat = "";
                  RemoteTabTitleFormat = "";
                };
                "Interaction Options".AutoCopySelectedText = false;
              };
            };
          };
        };
    })
  ];
}
