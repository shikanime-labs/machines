{ config, pkgs, ... }:

let
  builders = pkgs.callPackage ../../nixos/lib/builders.nix { };
  fleet = pkgs.callPackage ../../nixos/lib/fleet.nix { };
in
{
  nix = {
    buildMachines = builders.mkBuildMachines {
      beelinkHosts = fleet.beelinkHosts;
      hostName = config.networking.hostName;
      rpiHosts = [ ];
    };

    distributedBuilds = true;

    linux-builder = {
      enable = false;
      ephemeral = true;
      systems = [ "aarch64-linux" ];
    };

    settings.builders-use-substitutes = true;
  };
}
