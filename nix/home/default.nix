# home-manager modules for these dotfiles; `inputs` are this flake's.
{ inputs }:
{
  imports = [
    ./live.nix
    ./cli.nix
    (import ./claude.nix { inherit inputs; })
    ./gpg.nix
    (import ./nvim.nix { inherit inputs; })
    (import ./plasma.nix { inherit inputs; })
    ./secrets.nix
    ./ssh.nix
    ./terminals.nix
    ./zsh.nix
  ];
}
