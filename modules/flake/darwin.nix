{ self, ... }:

{ inputs, ... }:

let
  system = "aarch64-darwin";
in
{
  flake = {
    darwinConfigurations.telsha = inputs.nix-darwin.lib.darwinSystem {
      pkgs = import inputs.nixpkgs {
        inherit system;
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
          ];
        }
        # Home Manager defaults services.hermes-agent.package to upstream's own
        # package, which stamps 0.0.0. The fleet wrapper in pkgs/hermes-agent
        # is Linux-only (modules/flake/packages.nix), so carry the release
        # identity alone here.
        {
          home-manager.sharedModules = [
            (
              _:
              let
                pin = import ../../pkgs/hermes-agent/pin.nix;
                # Fails evaluation while pin.nix lags the hermes-agent input.
                identity =
                  assert inputs.hermes-agent.rev or null == pin.rev;
                  {
                    inherit (pin) version distance;
                  };
              in
              {
                services.hermes-agent.package = inputs.hermes-agent.packages.${system}.default.override identity;
              }
            )
          ];
        }
      ];
    };
    packages.aarch64-darwin.telsha = self.darwinConfigurations.telsha.system;
  };
}
