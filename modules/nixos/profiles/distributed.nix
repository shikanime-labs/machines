{ config, pkgs, ... }:

let
  builders = pkgs.callPackage ../lib/builders.nix { };
  fleet = pkgs.callPackage ../lib/fleet.nix { };
in
{
  nix = {
    buildMachines = builders.mkBuildMachines {
      inherit (fleet) beelinkHosts;
      inherit (fleet) rpiHosts;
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

  programs.ssh.knownHosts = builtins.mapAttrs (_name: publicKey: { inherit publicKey; }) (
    builders.mkKnownHosts {
      inherit (fleet) knownHosts;
      hostName = config.networking.hostName;
    }
  );
}
