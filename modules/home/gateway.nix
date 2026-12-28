{ osConfig, ... }:

{
  imports = [ ./ai.nix ];
  services.hermes-agent = {
    environmentFiles = [
      osConfig.sops.templates.hermes-agent-env.path
      osConfig.sops.templates.hermes-agent-peer-keys-env.path
      osConfig.sops.templates.hermes-agent-a2a-env.path
      osConfig.sops.templates.hermes-agent-providers-env.path
      osConfig.sops.templates.hermes-agent-desktop-token-env.path
    ];
    gateway.enable = true;
  };
}
