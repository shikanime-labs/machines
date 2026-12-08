{
  config,
  lib,
  ...
}:

let
  builders = import ../lib/builders.nix;
  fleet = import ../lib/fleet.nix;
  inherit (builders) mkBuildMachines mkKnownHosts;
  inherit (fleet) beelinkHosts rpiHosts knownHosts;
in
{
  nix = {
    buildMachines = mkBuildMachines {
      inherit lib beelinkHosts rpiHosts;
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
    mkKnownHosts {
      inherit lib knownHosts;
      hostName = config.networking.hostName;
    }
  );
}
