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
    {
      services.comin.package = inputs.comin.packages.${system}.comin.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [
          (inputs.nixpkgs.legacyPackages.${system}.fetchpatch {
            hash = "sha256-+GiqoF+M5riOBd3KMUpEfin/tGtUKD0CvsB7nOscjDs=";
            name = "comin-darwin-activation.patch";
            url = "https://github.com/nlewo/comin/compare/f875e767d31b365e7e01067b92dd63ff3cc7e1c6...2169fe5457954789fe5fa423f266493d37f0a1fb.diff";
          })
        ];
      });
    }
  ];
  baseHomeModules = [
    {
      home-manager.sharedModules = [
        inputs.colemak.homeModules.default
        inputs.devlib.homeModules.default
        inputs.hermes-agent.homeManagerModules.default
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
