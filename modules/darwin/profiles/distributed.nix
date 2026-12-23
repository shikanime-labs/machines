{ config, pkgs, ... }:

let
  builders = pkgs.callPackage ../../lib/builders.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
in
{
  nix = {
    buildMachines = builders.mkBuildMachines {
      inherit (fleet) hosts;
      inherit (config.networking) hostName;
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
