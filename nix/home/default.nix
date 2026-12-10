# home-manager modules for these dotfiles; `inputs` are this flake's.
{ inputs }:
{
  imports = [
    ./live.nix
    ./cli.nix
    ./gpg.nix
    (import ./nvim.nix { inherit inputs; })
    (import ./plasma.nix { inherit inputs; })
    ./ssh.nix
    ./terminals.nix
    ./zsh.nix
  ];
}
