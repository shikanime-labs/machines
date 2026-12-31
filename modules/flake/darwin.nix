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
    "${inputs.comin}/nix/module-options.nix"
    (
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        cominConfig = import "${inputs.comin}/nix/comin-config.nix" { inherit config lib pkgs; };
      in
      {
        environment = {
          etc."comin.yaml".source = cominConfig.cominConfigYaml;
          systemPackages = [ config.services.comin.package ];
        };
        launchd.daemons.comin = {
          command = "/nix/var/nix/profiles/system/sw/bin/comin run --config /nix/var/nix/profiles/system/etc/comin.yaml";
          serviceConfig = {
            EnvironmentVariables.PATH = "/nix/var/nix/profiles/system/sw/bin:/usr/bin:/bin";
            KeepAlive = true;
            Label = "com.github.nlewo.comin";
            RunAtLoad = true;
            StandardErrorPath = "/var/log/comin.log";
            StandardOutPath = "/var/log/comin.log";
          };
        };
        services.comin = {
          package = inputs.comin.packages.${system}.comin;
          postDeploymentCommand = pkgs.writeShellScript "restart-comin" ''
            if [[ "$COMIN_STATUS" == done ]]; then
              /bin/launchctl kickstart -k system/com.github.nlewo.comin
            fi
          '';
        };
      }
    )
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
