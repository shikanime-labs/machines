{
  config,
  osConfig,
  pkgs,
  ...
}:

let
  peers = pkgs.callPackage ../lib/peers.nix { };
in
{
  imports = [ ./ai.nix ];
  services.hermes-agent = {
    environmentFiles = peers.mkHermesGatewayEnv {
      inherit (osConfig.sops) templates;
      owner = config.home.username;
    };
    gateway.enable = true;
  };
}
