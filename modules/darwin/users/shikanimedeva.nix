{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  inherit (config.networking) hostName;
  ageKeyFile = config.sops.secrets.shikanime-age-keys.path;
  fleet = import ../../lib/fleet.nix;
  peers = pkgs.callPackage ../../lib/peers.nix { };
  toDhall = generators.toDhall { };
in
{
  home-manager.users.shikanimedeva = { config, ... }: {
    imports = [
      ../../home/ai.nix
      ../../home/base.nix
      ../../home/cloud.nix
      ../../home/fontconfig.nix
      ../../home/ghostty.nix
      ../../home/helix.nix
      ../../home/starship.nix
      ../../home/vcs.nix
      ../../home/workstation.nix
      ../../home/zed-editor.nix
    ];

    home = {
      sessionVariables.SSH_AUTH_SOCK = "${config.home.homeDirectory}/Library/Containers/com.bitwarden.desktop/Data/.bitwarden-ssh-agent.sock";

      file."cachix/cachix.dhall".source =
        config.lib.file.mkOutOfStoreSymlink config.sops.templates.cachix-config.path;
    };

    identities = {
      enable = true;

      ghstack.enable = true;

      glab.enable = true;

      gouv = {
        enable = true;
        git.condition = "gitpath:${config.home.homeDirectory}/Source/Repos/github.com/cloud-pi-native";
        jj.extraConfig."--when".repositories = [
          "${config.home.homeDirectory}/Source/Repos/github.com/cloud-pi-native"
        ];
      };

      automata = {
        enable = true;
        git.condition = "gitpath:${config.home.homeDirectory}/Source/Repos/github.com/yorha-automata";
        jj.extraConfig."--when".repositories = [
          "${config.home.homeDirectory}/Source/Repos/github.com/yorha-automata"
        ];
      };

      shikanime.enable = true;
    };

    nix.extraOptions = "!include ${config.sops.templates.nix-user-config.path}";

    programs = {
      bash.enable = true;

      docker-cli = {
        contexts.rancher-desktop = {
          Endpoints = {
            docker = {
              Host = "unix://${config.home.homeDirectory}/.rd/docker.sock";
              SkipTLSVerify = false;
            };
          };
          Metadata.Description = "Rancher Desktop moby context";
        };
        settings = {
          credsStore = "osxkeychain";
          currentContext = "rancher-desktop";
        };
      };

      zsh.enable = true;

      hermes-agent.enable = true;
    };

    services.hermes-agent = {
      environmentFiles = [
        config.sops.templates.hermes-agent-env.path
        config.sops.templates.hermes-agent-peer-keys-env.path
        config.sops.templates.hermes-agent-a2a-env.path
        config.sops.templates.hermes-agent-providers-env.path
        config.sops.templates.hermes-agent-desktop-token-env.path
      ];

      settings =
        peers.mkHermesA2aSettings {
          a2aTargets = peers.a2aTargets {
            inherit (fleet) hosts;
            inherit hostName;
          };

          otherPeers = peers.otherPeers {
            inherit (fleet) hosts;
            inherit hostName;
          };
        }
        // {
          secrets.command = {
            command = "security find-generic-password -a hermes-agent -s hermes-secrets -w | base64 -d";
            enabled = true;
          };
        };
    };

    sops = {
      age.keyFile = ageKeyFile;

      defaultSopsFile = ../../../secrets/shikanime.enc.yaml;
      defaultSopsFormat = "yaml";
      secrets = {
        cachix-token = { };
        nix-github-token = { };
      }
      // peers.mkSopsA2aSecrets {
        inherit (fleet) hosts;
        sopsFile = ../../../secrets/machine.enc.yaml;
      }
      // peers.mkSopsGatewaySecrets { sopsFile = ../../../secrets/machine.enc.yaml; };
      templates = {
        cachix-config.content = toDhall {
          authToken = config.sops.placeholder.cachix-token;
          hostname = "https://cachix.org";
        };
        nix-user-config.content = ''
          extra-access-tokens = github.com=${config.sops.placeholder.nix-github-token}
        '';
      }
      // peers.mkSopsA2aTemplates {
        a2aTargets = peers.a2aTargets {
          inherit (fleet) hosts;
          inherit hostName;
        };
        inherit hostName;
        hubTrust = peers.hubTrust {
          inherit (fleet) hosts;
          inherit hostName;
        };
        otherPeers = peers.otherPeers {
          inherit (fleet) hosts;
          inherit hostName;
        };
        placeholder = config.sops.placeholder;
      }
      // peers.mkSopsGatewayTemplates { placeholder = config.sops.placeholder; };
    };
  };
}
