{ config, ... }:

{
  imports = [ ./node.nix ];
  services.rke2 = {
    role = "agent";
    tokenFile = config.sops.secrets.rke2-token.path;
  };
  sops.secrets.rke2-token.restartUnits = [ "rke2-agent.service" ];
}
