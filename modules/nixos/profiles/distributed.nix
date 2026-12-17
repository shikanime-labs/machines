{
  config,
  lib,
  ...
}:

let
  inherit lib;
  builders = import ../lib/builders.nix;
  fleet = import ../lib/fleet.nix;
in
{
  nix = {
    buildMachines = builders.mkBuildMachines {
      inherit lib;
      hostName = config.networking.hostName;
      inherit (fleet) beelinkHosts rpiHosts;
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
      hostName = config.networking.hostName;
      knownHosts = fleet.knownHosts;
    }
  );
}
