{ config, pkgs, ... }:

let
  builders = pkgs.callPackage ../../lib/builders.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
in
{
  nix = {
    buildMachines = builders.mkBuildMachines {
      inherit (config.networking) hostName;
      inherit (fleet) hosts;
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
