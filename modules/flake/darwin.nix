{ self, ... }:

{ inputs, ... }:

let
  catppuccinModules = [
    {
      home-manager.sharedModules = [
        inputs.catppuccin.homeModules.default
        { catppuccin.sources.palette = inputs.catppuccin-palette.outPath; }
      ];
    }
  ];
  mkCominModules = system: [
    inputs.comin.darwinModules.comin
    { services.comin.package = inputs.comin.packages.${system}.comin; }
  ];
  baseHomeModules = [
    {
      home-manager.sharedModules = [
        inputs.colemak.homeModules.default
        inputs.devlib.homeModules.default
        inputs.hermes-agent.homeManagerModules.default
        inputs.skills.homeModules.coder-profile
        inputs.skills.homeModules.designer-profile
        inputs.skills.homeModules.orchestrator-profile
        inputs.skills.homeModules.reviewer-profile
      ];
    }
  ];
  mkBaseModules =
    system:
    [
      inputs.sops-nix.darwinModules.default
      inputs.home-manager.darwinModules.default
    ]
    ++ baseHomeModules
    ++ catppuccinModules
    ++ (mkCominModules system);
in
{
  flake = {
    darwinConfigurations.telsha = inputs.nix-darwin.lib.darwinSystem {
      modules = [
        ../../modules/darwin/hosts/telsha/darwin-configuration.nix
      ]
      ++ (mkBaseModules "aarch64-darwin");
      pkgs = import inputs.nixpkgs {
        config.allowUnfree = true;
        system = "aarch64-darwin";
      };
    };
    packages.aarch64-darwin.telsha = self.darwinConfigurations.telsha.system;
  };
}
