{
  config,
  lib,
  ...
}:

let
  builders = import ../lib/builders.nix;
  fleet = import ../lib/fleet.nix;
in
{
  nix = {
    buildMachines = builders.mkBuildMachines {
      inherit lib;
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

  programs.ssh.knownHosts = builtins.mapAttrs (name: publicKey: {
    inherit publicKey;
  }) (
    builders.mkKnownHosts {
      inherit lib;
      knownHosts = fleet.knownHosts;
      hostName = config.networking.hostName;
    }
  );
}
