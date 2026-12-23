{ self, ... }:

{ inputs, ... }:

let
  mkCominModule = system: {
    imports = [ inputs.comin.darwinModules.comin ];
    services.comin.package = inputs.comin.packages.${system}.comin;
  };

  mkHermesAgentHomeModule = system: {
    services.hermes-agent = {
      extraPlugins = [
        inputs.self.packages.${system}.hermes-plugin-honcho
        inputs.self.packages.${system}.hermes-plugin-lcm
        inputs.self.packages.${system}.hermes-plugin-memory-wiki
        inputs.self.packages.${system}.hermes-plugin-ponytail
      ];
      package = inputs.self.packages.${system}.hermes-agent;
    };
  };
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
        (mkCominModule "aarch64-darwin")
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
