{ config, ... }:

{
  imports = [ ./cluster.nix ];

  services.knix = {
    role = "agent";
    tokenFile = config.sops.secrets.rke2-token.path;
  };

  sops.secrets.rke2-token.restartUnits = [ "rke2-agent.service" ];
}
