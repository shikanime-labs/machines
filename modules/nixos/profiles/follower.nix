{ config, ... }:

{
  imports = [ ./machine.nix ];

  services.knix = {
    enable = true;
    tokenFile = config.sops.secrets.rke2-token.path;
  };

  sops.secrets.rke2-token.restartUnits = [ "rke2-server.service" ];
}
