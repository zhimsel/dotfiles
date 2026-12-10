# SSH client: the base every host shares, with keys served by 1Password's agent.
# Hosts are private: the consuming config adds them to programs.ssh.settings,
# merging in `config.lib.dotfiles.sshForwarding` for hosts that get agents forwarded.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.ssh;
  home = config.home.homeDirectory;
  darwin = pkgs.stdenv.hostPlatform.isDarwin;
  agent =
    if darwin then
      "${home}/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
    else
      "${home}/.1password/agent.sock";
  # gpg-agent's extra socket (restricted: can sign, can't manage keys).
  gpgExtra =
    if darwin then "${home}/.gnupg/S.gpg-agent.extra" else "/run/user/1000/gnupg/S.gpg-agent.extra";
in
{
  options.dotfiles.ssh.enable = lib.mkEnableOption "the SSH client config, with 1Password's agent";

  config = lib.mkIf cfg.enable {
    programs.ssh = {
      enable = true;
      # home-manager's old defaults go; the "*" block (always written last) replaces them.
      enableDefaultConfig = false;
      settings = {
        "github.com".User = "git";
        "*" = {
          IdentityAgent = ''"${agent}"'';
          AddKeysToAgent = "yes";
          ServerAliveInterval = 30;
          ServerAliveCountMax = 5;
          Compression = false;
          ConnectTimeout = 60;
        };
      };
    };
    # For ssh-add and tools that talk to the agent directly.
    home.sessionVariables.SSH_AUTH_SOCK = agent;

    # For hosts trusted with the agents: SSH's forwarded (1Password still asks per
    # use), and GPG's extra socket onto the remote agent's, to sign there (needs
    # `StreamLocalBindUnlink yes` in the server's sshd). One connection per host is
    # shared, so a burst of commands costs one 1Password approval.
    lib.dotfiles.sshForwarding = {
      ForwardAgent = true;
      RemoteForward = {
        bind.address = "/run/user/1000/gnupg/S.gpg-agent";
        host.address = gpgExtra;
      };
      ControlMaster = "auto";
      ControlPath = "~/.ssh/master-%r@%h:%p";
      ControlPersist = "1s";
    };
  };
}
