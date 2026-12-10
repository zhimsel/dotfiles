# home-manager modules for these dotfiles; `inputs` are this flake's.
{ inputs }:
{
  imports = [
    ./live.nix
    (import ./nvim.nix { inherit inputs; })
    (import ./plasma.nix { inherit inputs; })
    ./terminals.nix
  ];
}
