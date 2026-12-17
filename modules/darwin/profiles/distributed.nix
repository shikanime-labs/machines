{ config, lib, ... }:

let
  builders = import ../../nixos/lib/builders.nix;
  fleet = import ../../nixos/lib/fleet.nix;
  hostName = config.networking.hostName;
in
{
  nix = {
    buildMachines = builders.mkBuildMachines {
      inherit lib hostName;
      inherit (fleet) beelinkHosts;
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
