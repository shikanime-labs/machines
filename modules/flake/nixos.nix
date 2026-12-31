{ inputs, ... }:

let
  baseHomeModules = [ { home-manager.sharedModules = [ inputs.colemak.homeModules.default ]; } ];
  catppuccinModules = [
    inputs.catppuccin.nixosModules.default
    {
      catppuccin.sources.palette = inputs.catppuccin-palette.outPath;
      home-manager.sharedModules = [
        inputs.catppuccin.homeModules.default
        { catppuccin.sources.palette = inputs.catppuccin-palette.outPath; }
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
    ++ catppuccinModules
    ++ (mkCominModules system);
  clusterModules = [ inputs.disko.nixosModules.default ];
  mkCuaDriverModules = system: [
    inputs.cua.nixosModules.cua-driver
    { services.cua-driver.package = inputs.cua.packages.${system}.default; }
  ];
  hermesAgentModules = [
    {
      home-manager.sharedModules = [
        inputs.hermes-agent.homeManagerModules.default
        inputs.skills.homeModules.coder-profile
        inputs.skills.homeModules.designer-profile
        inputs.skills.homeModules.orchestrator-profile
        inputs.skills.homeModules.reviewer-profile
      ];
    }
  ];
  mkAiModules = system: hermesAgentModules ++ (mkCuaDriverModules system);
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
    ++ [ { home-manager.sharedModules = [ inputs.devlib.homeModules.default ]; } ];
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
  flake.nixosConfigurations = {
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
  perSystem = { lib, system, ... }: {
    packages = lib.optionalAttrs (system == "x86_64-linux") {
      node-test =
        (import inputs.nixpkgs {
          inherit system;
          config.allowUnfree = true;
        }).testers.runNixOSTest
          {
            imports = [ ../../tests/node.nix ];
            _module.args.modules = mkBeelinkClusterModules system;
          };
    };
  };
}
