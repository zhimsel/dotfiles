# Terminal emulators on trial (Ghostty, kitty, Alacritty), configured alike from one
# palette and font so the comparison is about the terminals themselves.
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
  # ANSI 0-15 (base16-shell's mapping).
  ansi = map (b: base.${b}) [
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
  hex = c: "#${c}";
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
  };

  config = lib.mkMerge [
    (lib.mkIf (cfg.ghostty.enable || cfg.kitty.enable || cfg.alacritty.enable) {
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
  ];
}
