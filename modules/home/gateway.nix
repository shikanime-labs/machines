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
    environmentFiles =
      map
        (
          name:
          peers.mkSopsEnvPath {
            inherit name;
            inherit (osConfig.sops) templates;
            owner = config.home.username;
          }
        )
        [
          "hermes-agent"
          "hermes-agent-a2a"
          "hermes-agent-desktop"
          "hermes-agent-github"
          "hermes-agent-peer"
        ];
    gateway.enable = true;
  };
}
