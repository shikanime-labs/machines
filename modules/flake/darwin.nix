{ self, ... }:

{ inputs, ... }:

let
  mkCominModules = system: [
    inputs.comin.darwinModules.comin
    { services.comin.package = inputs.comin.packages.${system}.comin; }
  ];

  mkHermesAgentHomeModules = system: [
    inputs.hermes-agent.homeManagerModules.default
    {
      services.hermes-agent = {
        extraPlugins = [
          inputs.self.packages.${system}.hermes-plugin-honcho
          inputs.self.packages.${system}.hermes-plugin-lcm
          inputs.self.packages.${system}.hermes-plugin-memory-wiki
          inputs.self.packages.${system}.hermes-plugin-ponytail
        ];
        package = inputs.self.packages.${system}.hermes-agent;
      };
    }
  ];

  mkBaseHomeModules = system: [
    {
      home-manager.sharedModules = [
        inputs.catppuccin.homeModules.default
        inputs.colemak.homeModules.default
        inputs.devlib.homeModules.default
        inputs.identities.homeModules.default
        inputs.skills.homeModules.skills
        inputs.sops-nix.homeModules.default
      ]
      ++ (mkHermesAgentHomeModules system);
    }
  ];

  mkBaseModules =
    system:
    [
      inputs.sops-nix.darwinModules.default
      inputs.home-manager.darwinModules.default
    ]
    ++ (mkBaseHomeModules system)
    ++ (mkCominModules system);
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
      ]
      ++ (mkBaseModules "aarch64-darwin");
    };
    packages.aarch64-darwin.telsha = self.darwinConfigurations.telsha.system;
  };
}
