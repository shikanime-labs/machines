{ self, ... }:

{ inputs, ... }:

let
  mkHermesAgentHomeModule = import ./hermes-agent.nix inputs;
in

{
  flake = {
    darwinConfigurations.telsha = inputs.nix-darwin.lib.darwinSystem {
      pkgs = import inputs.nixpkgs {
        system = "aarch64-darwin";
        config.allowUnfree = true;
      };
      modules = [
        ../../modules/darwin/hosts/telsha/darwin-configuration.nix
        inputs.home-manager.darwinModules.default
        inputs.comin.darwinModules.comin
        inputs.sops-nix.darwinModules.default
        {
          home-manager.sharedModules = [
            inputs.catppuccin.homeModules.default
            inputs.colemak.homeModules.default
            inputs.devlib.homeModules.default
            inputs.hermes-agent.homeManagerModules.default
            inputs.identities.homeModules.default
            inputs.sops-nix.homeModules.default
            inputs.skills.homeModules.skills
            (mkHermesAgentHomeModule "aarch64-darwin")
          ];
        }
      ];
    };
    packages.aarch64-darwin.telsha = self.darwinConfigurations.telsha.system;
  };
}
