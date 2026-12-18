{ config, pkgs, ... }:

let
  builders = pkgs.callPackage ../lib/builders.nix { };
  fleet = pkgs.callPackage ../lib/fleet.nix { };
in
{
  nix = {
    buildMachines = builders.mkBuildMachines {
      beelinkHosts = fleet.beelinkHosts;
      rpiHosts = fleet.rpiHosts;
      hostName = config.networking.hostName;
    };

    distributedBuilds = true;

    settings = {
      trusted-users = [ "builder" ];
      builders-use-substitutes = true;
      connect-timeout = 15;
    };
  };

  programs.ssh.extraConfig = ''
    Host *.taila659a.ts.net
      ServerAliveInterval 30
      ServerAliveCountMax 3
      ConnectTimeout 15
  '';

  programs.ssh.knownHosts =
    builtins.mapAttrs
      (name: publicKey: {
        inherit publicKey;
      })
      (
        builders.mkKnownHosts {
          knownHosts = fleet.knownHosts;
          hostName = config.networking.hostName;
        }
      );
}
