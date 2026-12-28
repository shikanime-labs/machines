{ config, osConfig, ... }:

{
  imports = [ ./ai.nix ];
  services.hermes-agent = {
    environmentFiles = [
      osConfig.sops.templates."hermes-agent-${config.home.username}-env".path
      osConfig.sops.templates."hermes-agent-peer-keys-${config.home.username}-env".path
      osConfig.sops.templates."hermes-agent-a2a-${config.home.username}-env".path
      osConfig.sops.templates."hermes-agent-providers-${config.home.username}-env".path
      osConfig.sops.templates."hermes-agent-desktop-token-${config.home.username}-env".path
    ];
    gateway.enable = true;
  };
}
