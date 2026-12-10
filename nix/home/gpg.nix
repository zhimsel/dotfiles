# GPG for signing commits (git's commit.gpgsign); SSH keys live in 1Password
# (ssh.nix), so the agent no longer serves SSH.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.gpg;
  ttl = 864000; # 10 days: unlock the key once, not per commit
in
{
  options.dotfiles.gpg.enable = lib.mkEnableOption "GPG and its agent, for signing";

  config = lib.mkIf cfg.enable {
    programs.gpg = {
      enable = true;
      settings = {
        default-key = "CA5B6466CFA962A5";
        keyserver = "hkps://keys.openpgp.org";
        keyserver-options = "auto-key-retrieve";
        no-greeting = true;
        no-emit-version = true;
        use-agent = true;
      };
    };

    services.gpg-agent = {
      enable = true;
      # Forwarded to servers (ssh.nix's forwarding hosts), to sign there.
      enableExtraSocket = true;
      defaultCacheTtl = ttl;
      maxCacheTtl = ttl;
      pinentry.package =
        if pkgs.stdenv.hostPlatform.isDarwin then pkgs.pinentry_mac else pkgs.pinentry-qt;
    };
  };
}
