{
  config,
  lib,
  ...
}:

let
  builders = import ../lib/builders.nix {
    inherit (config.networking) hostName;
    inherit lib;
  };
in
{
  nix = {
    inherit (builders) buildMachines;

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
  }) builders.knownHosts;
}
