{ self, ... }:

{ inputs, ... }:

let
  mkCominModules = system: [
    inputs.comin.darwinModules.comin
    { services.comin.package = inputs.comin.packages.${system}.comin; }
  ];
  baseHomeModules = [
    {
      home-manager.sharedModules = [
        inputs.catppuccin.homeModules.default
        inputs.colemak.homeModules.default
        inputs.devlib.homeModules.default
        inputs.identities.homeModules.default
        inputs.skills.homeModules.skills
        inputs.sops-nix.homeModules.default
      ];
    }
  ];
  mkHermesAgentModules = system: [
    {
      home-manager.sharedModules = [
        inputs.hermes-agent.homeManagerModules.default
        { services.hermes-agent.package = self.packages.${system}.hermes-agent; }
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
    ++ (mkHermesAgentModules system)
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
