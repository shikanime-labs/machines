{ inputs, ... }:

let
  baseHomeModule = {
    home-manager.sharedModules = [
      inputs.catppuccin.homeModules.default
      inputs.colemak.homeModules.default
      inputs.hermes-agent.homeManagerModules.default
      inputs.sops-nix.homeModules.default
    ];
  };

  baseModules = [
    inputs.comin.nixosModules.comin
    inputs.sops-nix.nixosModules.default
    ../../modules/nixos/profiles/sops.nix
    inputs.home-manager.nixosModules.default
    inputs.colemak.nixosModules.default
    baseHomeModule
    ../../modules/nixos/profiles/home-manager-units-placed.nix
  ];

  clusterModules = [
    inputs.disko.nixosModules.default
    inputs.knix.nixosModules.default
  ];

  mkCuaDriverModule = system: {
    services.cua-driver.package = inputs.cua.packages.${system}.default;
  };

  mkHermesAgentModule = system: { pkgs, ... }: {
    services.hermes-agent.package = pkgs.callPackage ../../pkgs/hermes-agent/default.nix {
      hermes-agent = inputs.hermes-agent.packages.${system}.default;
    };
  };

  mkAiModules = system: [
    inputs.cua.nixosModules.cua-driver
    inputs.hermes-agent.nixosModules.default
    inputs.noctalia.nixosModules.default
    inputs.noctalia-greeter.nixosModules.default
    inputs.skills.nixosModules.skills
    (mkCuaDriverModule system)
    (mkHermesAgentModule system)
    {
      home-manager.sharedModules = [
        inputs.identities.homeModules.default
        inputs.skills.homeModules.skills
      ];
    }
  ];

  mkBeelinkClusterModules =
    system:
    [
      inputs.nixos-hardware.nixosModules.common-cpu-intel
      inputs.nixos-hardware.nixosModules.common-pc-ssd
    ]
    ++ (mkAiModules system)
    ++ baseModules
    ++ clusterModules;

  mkAmdGpuClusterModules =
    system:
    [
      inputs.nixos-hardware.nixosModules.common-cpu-amd
      inputs.nixos-hardware.nixosModules.common-pc-ssd
      inputs.nixos-hardware.nixosModules.common-gpu-amd
    ]
    ++ (mkAiModules system)
    ++ baseModules
    ++ clusterModules;

  mkRpi4ClusterModules =
    system:
    [
      inputs.nixos-hardware.nixosModules.raspberry-pi-4
      inputs.impermanence.nixosModules.default
    ]
    ++ (mkAiModules system)
    ++ baseModules
    ++ clusterModules;

  mkRpi5ClusterModules =
    system:
    [
      inputs.nixos-hardware.nixosModules.raspberry-pi-5
      inputs.impermanence.nixosModules.default
    ]
    ++ (mkAiModules system)
    ++ baseModules
    ++ clusterModules;

  mkWorkstationsModules =
    system:
    (mkAiModules system)
    ++ baseModules
    ++ [
      {
        home-manager.sharedModules = [
          inputs.devlib.homeModules.default
          inputs.identities.homeModules.default
          inputs.noctalia.homeModules.default
        ];
      }
    ];

  mkAutomataContainerdisk =
    system:
    (inputs.nixpkgs.lib.nixosSystem {
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      modules = [
        ../../modules/nixos/profiles/automata.nix
        ../../modules/nixos/users/hermes.nix
      ]
      ++ (mkWorkstationsModules system);
    }).config.system.build.containerdiskImage;

  mkAshiraNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      modules = [
        ../../modules/nixos/hosts/ashira/configuration.nix
      ]
      ++ (mkBeelinkClusterModules system);
    };

  mkFushiNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      modules = [ ../../modules/nixos/hosts/fushi/configuration.nix ] ++ (mkRpi4ClusterModules system);
    };

  mkNixtarNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      modules = [
        ../../modules/nixos/hosts/nixtar/configuration.nix
        inputs.nixos-hardware.nixosModules.common-cpu-intel
        inputs.nixos-hardware.nixosModules.common-pc-ssd
        inputs.nixos-hardware.nixosModules.common-gpu-nvidia
        inputs.knix.nixosModules.default
      ]
      ++ (mkWorkstationsModules system);
    };

  mkManashNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      modules = [
        ../../modules/nixos/hosts/manash/configuration.nix
      ]
      ++ (mkBeelinkClusterModules system);
    };

  mkMinishNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      modules = [ ../../modules/nixos/hosts/minish/configuration.nix ] ++ (mkRpi4ClusterModules system);
    };

  # MS-S1 Max (Strix Halo, gfx1151): x86_64 worker + ROCm inference. The
  # package set is instantiated here (not via module nixpkgs.config), so the
  # ROCm knob lives beside allowUnfree — module-level nixpkgs.config would
  # not reach this instance.
  mkSashinaNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      pkgs = import inputs.nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          rocmSupport = true;
        };
      };
      modules = [
        ../../modules/nixos/hosts/sashina/configuration.nix
      ]
      ++ (mkAmdGpuClusterModules system);
    };

  mkKushiraNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      pkgs = import inputs.nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          rocmSupport = true;
        };
      };
      modules = [
        ../../modules/nixos/hosts/kushira/configuration.nix
      ]
      ++ (mkAmdGpuClusterModules system);
    };

  mkDulvaNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      pkgs = import inputs.nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          rocmSupport = true;
        };
      };
      modules = [ ../../modules/nixos/hosts/dulva/configuration.nix ] ++ (mkAmdGpuClusterModules system);
    };

  mkSilvenNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      pkgs = import inputs.nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          rocmSupport = true;
        };
      };
      modules = [ ../../modules/nixos/hosts/silven/configuration.nix ] ++ (mkAmdGpuClusterModules system);
    };

  mkVorshaNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      pkgs = import inputs.nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          rocmSupport = true;
        };
      };
      modules = [ ../../modules/nixos/hosts/vorsha/configuration.nix ] ++ (mkAmdGpuClusterModules system);
    };

  mkNalshaNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      modules = [
        ../../modules/nixos/hosts/nalsha/configuration.nix
      ]
      ++ (mkBeelinkClusterModules system);
    };

  mkNemishiNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      modules = [ ../../modules/nixos/hosts/nemishi/configuration.nix ] ++ (mkRpi5ClusterModules system);
    };

in
{
  flake = {
    nixosConfigurations = {
      ashira = mkAshiraNixosConfiguration "x86_64-linux";
      dulva = mkDulvaNixosConfiguration "x86_64-linux";
      fushi = mkFushiNixosConfiguration "aarch64-linux";
      kushira = mkKushiraNixosConfiguration "x86_64-linux";
      manash = mkManashNixosConfiguration "x86_64-linux";
      minish = mkMinishNixosConfiguration "aarch64-linux";
      nalsha = mkNalshaNixosConfiguration "x86_64-linux";
      nemishi = mkNemishiNixosConfiguration "aarch64-linux";
      nixtar = mkNixtarNixosConfiguration "x86_64-linux";
      sashina = mkSashinaNixosConfiguration "x86_64-linux";
      silven = mkSilvenNixosConfiguration "x86_64-linux";
      vorsha = mkVorshaNixosConfiguration "x86_64-linux";
    };

  };

  perSystem = { lib, system, ... }: {
    packages = lib.optionalAttrs (system == "x86_64-linux" || system == "aarch64-linux") {
      automata-oci-image = mkAutomataContainerdisk system;
    };
  };
}
