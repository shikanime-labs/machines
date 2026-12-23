{ config, ... }:

{
  imports = [ ./machine.nix ];

  services.forgejo-runner = {
    instances = {
      codeberg = {
        enable = true;
        secrets.server.connections.default.token_url = config.sops.secrets.codeberg-runner-auth-token.path;
        settings.runner.labels = [
          "docker:docker://node:22-bookworm"
          "nixos-latest:docker://nixos/nix"
          "native:host"
        ];
        settings.server.connections.default = {
          url = "https://codeberg.org";
          uuid = "2386bbfc-04e5-4d87-9251-d08c67ab86fc";
        };
      };
      forgejo = {
        enable = true;
        secrets.server.connections.default.token_url = config.sops.secrets.forgejo-runner-auth-token.path;
        settings.runner.labels = [
          "docker:docker://node:22-bookworm"
          "nixos-latest:docker://nixos/nix"
          "native:host"
        ];
        settings.server.connections.default = {
          url = "https://forgejo.i.shikanime.studio";
          uuid = "5cc9b69c-45d8-4bb2-a472-f3eb5e04f859";
        };
      };
    };
  };

  sops = {
    secrets = {
      codeberg-runner-auth-token = {
        restartUnits = [ "forgejo-runner-codeberg.service" ];
        sopsFile = ../../../secrets/builder.enc.yaml;
      };
      forgejo-runner-auth-token = {
        restartUnits = [ "forgejo-runner-forgejo.service" ];
        sopsFile = ../../../secrets/builder.enc.yaml;
      };
    };
    templates = { };
  };

  virtualisation.docker = {
    daemon.settings = {
      fixed-cidr-v6 = "fd00::/80";
      ipv6 = true;
    };
    enable = true;
  };
}
