{ config, lib, ... }:

let
  inherit (import ../../nixos/lib/builders.nix) mkBuildMachines;
  inherit (import ../../nixos/lib/fleet.nix) beelinkHosts;
in
{
  nix = {
    buildMachines = mkBuildMachines {
      inherit lib beelinkHosts;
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
