{
  description = "zhimsel's dotfiles, with home-manager modules to run them";

  inputs = {
    # nvim 0.11.6, the last 0.11 in nixpkgs: the plugin pins in lazy-lock.json break
    # on 0.12. Drop it when the config moves to 0.12.
    nixpkgs-nvim.url = "github:NixOS/nixpkgs/832efc09b4caf6b4569fbf9dc01bec3082a00611";

    # Declarative KDE Plasma settings (dotfiles.plasma). Only its module is used, which
    # takes pkgs from the config it's in, so its own nixpkgs and home-manager never load.
    plasma-manager.url = "github:nix-community/plasma-manager";

    # Third-party Claude Code skills and agents (dotfiles.claude), linked from their
    # upstream repos rather than copied in; `nix flake update <input>` bumps one.
    caveman = {
      url = "github:JuliusBrussee/caveman";
      flake = false;
    };
    julius-skills = {
      url = "github:JuliusBrussee/skills";
      flake = false;
    };
    vercel-skills = {
      url = "github:vercel-labs/skills";
      flake = false;
    };
    jeffallan-skills = {
      url = "github:Jeffallan/claude-skills";
      flake = false;
    };
    hashicorp-skills = {
      url = "github:hashicorp/agent-skills";
      flake = false;
    };
    xixu-skills = {
      url = "github:xixu-me/skills";
      flake = false;
    };
  };

  outputs = inputs: {
    # Import it into a home-manager config, then turn parts on (`dotfiles.nvim.enable`)
    # and say where the checkout is (`dotfiles.checkout`).
    homeModules.default = import ./nix/home { inherit inputs; };
  };
}
