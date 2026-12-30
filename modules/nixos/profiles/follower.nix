{ config, ... }:

{
  imports = [ ./leader.nix ];
  services.rke2.tokenFile = config.sops.secrets.rke2-token.path;
  sops.secrets.rke2-token.restartUnits = [ "rke2-server.service" ];
}
