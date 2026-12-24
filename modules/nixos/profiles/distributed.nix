{ config, pkgs, ... }:

let
  builders = pkgs.callPackage ../../lib/builders.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
in
{
  nix = {
    buildMachines = builtins.filter (machine: machine.system != pkgs.stdenv.hostPlatform.system) (
      builders.mkBuildMachines {
        inherit (config.networking) hostName;
        inherit (fleet) hosts;
      }
    );

    distributedBuilds = true;

    settings = {
      builders-use-substitutes = true;
      connect-timeout = 15;
      trusted-users = [ "builder" ];
    };
  };

  programs.ssh.extraConfig = ''
    Host *.taila659a.ts.net
      ServerAliveInterval 30
      ServerAliveCountMax 3
      ConnectTimeout 15
  '';

  programs.ssh.knownHosts = builtins.mapAttrs (_name: publicKey: { inherit publicKey; }) (
    builders.mkSshKnownHosts {
      inherit (config.networking) hostName;
      inherit (fleet) hosts;
    }
  );
}
