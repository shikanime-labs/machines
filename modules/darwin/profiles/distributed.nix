{ config, lib, ... }:

let
  builders = import ../../nixos/lib/builders.nix;
  fleet = import ../../nixos/lib/fleet.nix;
  inherit (builders) mkBuildMachines;
  inherit (fleet) beelinkHosts;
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
