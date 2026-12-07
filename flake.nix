{
  description = "zhimsel's dotfiles, with home-manager modules to run them";

  inputs = {
    # nvim 0.11.6, the last 0.11 in nixpkgs: the plugin pins in lazy-lock.json break
    # on 0.12. Drop it when the config moves to 0.12.
    nixpkgs-nvim.url = "github:NixOS/nixpkgs/832efc09b4caf6b4569fbf9dc01bec3082a00611";
  };

  outputs = inputs: {
    # Import it into a home-manager config, then turn parts on (`dotfiles.nvim.enable`)
    # and say where the checkout is (`dotfiles.checkout`).
    homeModules.default = import ./nix/home { inherit inputs; };
  };
}
