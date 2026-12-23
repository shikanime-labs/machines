{ inputs, ... }:

let
  baseHomeModules = [
    {
      home-manager.sharedModules = [
        inputs.catppuccin.homeModules.default
        inputs.colemak.homeModules.default
        inputs.sops-nix.homeModules.default
      ];
    }
  ];

  mkCominModules = system: [
    inputs.comin.nixosModules.comin
    { services.comin.package = inputs.comin.packages.${system}.comin; }
  ];

  mkBaseModules =
    system:
    [
      inputs.sops-nix.nixosModules.default
      inputs.home-manager.nixosModules.default
      inputs.colemak.nixosModules.default
    ]
    ++ baseHomeModules
    ++ (mkCominModules system);

  clusterModules = [
    inputs.disko.nixosModules.default
    inputs.knix.nixosModules.default
  ];

  mkCuaDriverModules = system: [
    inputs.cua.nixosModules.cua-driver
    { services.cua-driver.package = inputs.cua.packages.${system}.default; }
  ];

  mkHermesAgentHomeModules = system: [
    inputs.hermes-agent.homeManagerModules.default
    {
      services.hermes-agent = {
        extraPlugins = [
          inputs.self.packages.${system}.hermes-plugin-hermes-mobile-app-connector
          inputs.self.packages.${system}.hermes-plugin-honcho
          inputs.self.packages.${system}.hermes-plugin-lcm
          inputs.self.packages.${system}.hermes-plugin-memory-wiki
          inputs.self.packages.${system}.hermes-plugin-ponytail
        ];
        package = inputs.self.packages.${system}.hermes-agent;
      };
    }
  ];

  mkHermesAgentModules = system: [
    inputs.hermes-agent.nixosModules.default
    {
      home-manager.sharedModules = mkHermesAgentHomeModules system;
      services.hermes-agent = {
        extraPlugins = [
          inputs.self.packages.${system}.hermes-plugin-advanced-delegation
          inputs.self.packages.${system}.hermes-plugin-honcho
          inputs.self.packages.${system}.hermes-plugin-hermes-security
          inputs.self.packages.${system}.hermes-plugin-hermes-mobile-app-connector
          inputs.self.packages.${system}.hermes-plugin-lcm
          inputs.self.packages.${system}.hermes-plugin-mcp-serve
          inputs.self.packages.${system}.hermes-plugin-memory-wiki
          inputs.self.packages.${system}.hermes-plugin-ponytail
        ];
        package = inputs.self.packages.${system}.hermes-agent;
      };
    }
  ];

  mkAiModules =
    system:
    [
      inputs.noctalia.nixosModules.default
      inputs.noctalia-greeter.nixosModules.default
      inputs.skills.nixosModules.skills
      {
        home-manager.sharedModules = [
          inputs.identities.homeModules.default
          inputs.skills.homeModules.skills
        ];
      }
    ]
    ++ (mkCuaDriverModules system)
    ++ (mkHermesAgentModules system);

  mkBeelinkClusterModules =
    system:
    [
      inputs.nixos-hardware.nixosModules.common-cpu-intel
      inputs.nixos-hardware.nixosModules.common-pc-ssd
    ]
    ++ (mkAiModules system)
    ++ (mkBaseModules system)
    ++ clusterModules;

  mkAmdGpuClusterModules =
    system:
    [
      inputs.nixos-hardware.nixosModules.common-cpu-amd
      inputs.nixos-hardware.nixosModules.common-pc-ssd
      inputs.nixos-hardware.nixosModules.common-gpu-amd
    ]
    ++ (mkAiModules system)
    ++ (mkBaseModules system)
    ++ clusterModules;

  mkRpi4ClusterModules =
    system:
    [
      inputs.nixos-hardware.nixosModules.raspberry-pi-4
      inputs.impermanence.nixosModules.default
    ]
    ++ (mkAiModules system)
    ++ (mkBaseModules system)
    ++ clusterModules;

  mkRpi5ClusterModules =
    system:
    [
      inputs.nixos-hardware.nixosModules.raspberry-pi-5
      inputs.impermanence.nixosModules.default
    ]
    ++ (mkAiModules system)
    ++ (mkBaseModules system)
    ++ clusterModules;

  mkWorkstationsModules =
    system:
    (mkAiModules system)
    ++ (mkBaseModules system)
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
      modules = [
        ../../modules/nixos/profiles/automata.nix
        ../../modules/nixos/users/operator-6o.nix
      ]
      ++ (mkWorkstationsModules system);
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    }).config.system.build.containerdiskImage;

  mkAshiraNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      modules = [
        ../../modules/nixos/hosts/ashira/configuration.nix
      ]
      ++ (mkBeelinkClusterModules system);
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    };

  mkFushiNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      modules = [ ../../modules/nixos/hosts/fushi/configuration.nix ] ++ (mkRpi4ClusterModules system);
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    };

  mkNixtarNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      modules = [
        ../../modules/nixos/hosts/nixtar/configuration.nix
        inputs.nixos-hardware.nixosModules.common-cpu-intel
        inputs.nixos-hardware.nixosModules.common-pc-ssd
        inputs.nixos-hardware.nixosModules.common-gpu-nvidia
        inputs.knix.nixosModules.default
      ]
      ++ (mkWorkstationsModules system);
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    };

  mkManashNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      modules = [
        ../../modules/nixos/hosts/manash/configuration.nix
      ]
      ++ (mkBeelinkClusterModules system);
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    };

  mkMinishNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      modules = [ ../../modules/nixos/hosts/minish/configuration.nix ] ++ (mkRpi4ClusterModules system);
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    };

  # MS-S1 Max (Strix Halo, gfx1151): x86_64 worker + ROCm inference. The
  # package set is instantiated here (not via module nixpkgs.config), so the
  # ROCm knob lives beside allowUnfree — module-level nixpkgs.config would
  # not reach this instance.
  mkSashinaNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      modules = [
        ../../modules/nixos/hosts/sashina/configuration.nix
      ]
      ++ (mkAmdGpuClusterModules system);
      pkgs = import inputs.nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          rocmSupport = true;
        };
      };
    };

  mkKushiraNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      modules = [
        ../../modules/nixos/hosts/kushira/configuration.nix
      ]
      ++ (mkAmdGpuClusterModules system);
      pkgs = import inputs.nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          rocmSupport = true;
        };
      };
    };

  mkTulvashNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      modules = [
        ../../modules/nixos/hosts/tulvash/configuration.nix
      ]
      ++ (mkAmdGpuClusterModules system);
      pkgs = import inputs.nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          rocmSupport = true;
        };
      };
    };

  mkKirveshNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      modules = [
        ../../modules/nixos/hosts/kirvesh/configuration.nix
      ]
      ++ (mkAmdGpuClusterModules system);
      pkgs = import inputs.nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          rocmSupport = true;
        };
      };
    };

  mkKrenshaNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      modules = [
        ../../modules/nixos/hosts/krensha/configuration.nix
      ]
      ++ (mkAmdGpuClusterModules system);
      pkgs = import inputs.nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          rocmSupport = true;
        };
      };
    };

  mkNalshaNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      modules = [
        ../../modules/nixos/hosts/nalsha/configuration.nix
      ]
      ++ (mkBeelinkClusterModules system);
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    };

  mkNemishiNixosConfiguration =
    system:
    inputs.nixpkgs.lib.nixosSystem {
      modules = [ ../../modules/nixos/hosts/nemishi/configuration.nix ] ++ (mkRpi5ClusterModules system);
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    };

in
{
  flake = {
    nixosConfigurations = {
      ashira = mkAshiraNixosConfiguration "x86_64-linux";
      fushi = mkFushiNixosConfiguration "aarch64-linux";
      kirvesh = mkKirveshNixosConfiguration "x86_64-linux";
      krensha = mkKrenshaNixosConfiguration "x86_64-linux";
      kushira = mkKushiraNixosConfiguration "x86_64-linux";
      manash = mkManashNixosConfiguration "x86_64-linux";
      minish = mkMinishNixosConfiguration "aarch64-linux";
      nalsha = mkNalshaNixosConfiguration "x86_64-linux";
      nemishi = mkNemishiNixosConfiguration "aarch64-linux";
      nixtar = mkNixtarNixosConfiguration "x86_64-linux";
      sashina = mkSashinaNixosConfiguration "x86_64-linux";
      tulvash = mkTulvashNixosConfiguration "x86_64-linux";
    };

  };

  perSystem = { lib, system, ... }: {
    packages = lib.optionalAttrs (system == "x86_64-linux" || system == "aarch64-linux") {
      automata-oci-image = mkAutomataContainerdisk system;
    };
  };
}
