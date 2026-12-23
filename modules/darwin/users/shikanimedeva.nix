{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
  peers = pkgs.callPackage ../../lib/peers.nix { };
  toDhall = generators.toDhall { };
in
{
  home-manager.users.shikanimedeva = home: {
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
      sessionVariables.SSH_AUTH_SOCK = "${home.config.home.homeDirectory}/Library/Containers/com.bitwarden.desktop/Data/.bitwarden-ssh-agent.sock";

      file."cachix/cachix.dhall".source =
        home.config.lib.file.mkOutOfStoreSymlink home.config.sops.templates.cachix-config.path;
    };

    identities = {
      enable = true;

      ghstack.enable = true;

      glab.enable = true;

      gouv = {
        enable = true;
        git.condition = "gitpath:${home.config.home.homeDirectory}/Source/Repos/github.com/cloud-pi-native";
        jj.extraConfig."--when".repositories = [
          "${home.config.home.homeDirectory}/Source/Repos/github.com/cloud-pi-native"
        ];
      };

      automata = {
        enable = true;
        git.condition = "gitpath:${home.config.home.homeDirectory}/Source/Repos/github.com/yorha-automata";
        jj.extraConfig."--when".repositories = [
          "${home.config.home.homeDirectory}/Source/Repos/github.com/yorha-automata"
        ];
      };

      shikanime.enable = true;
    };

    nix.extraOptions = "!include ${home.config.sops.templates.nix-user-config.path}";

    programs = {
      bash.enable = true;

      docker-cli = {
        contexts.rancher-desktop = {
          Endpoints = {
            docker = {
              Host = "unix://${home.config.home.homeDirectory}/.rd/docker.sock";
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
            inherit (config.networking) hostName;
          };

          otherPeers = peers.otherPeers {
            inherit (fleet) hosts;
            inherit (config.networking) hostName;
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
      age.keyFile = config.sops.secrets.shikanime-age-keys.path;
      defaultSopsFile = ../../../secrets/shikanime.enc.yaml;
      defaultSopsFormat = "yaml";
      secrets = {
        cachix-token = { };
        nix-github-token = { };
      };
      templates = {
        cachix-config.content = toDhall {
          authToken = home.config.sops.placeholder.cachix-token;
          hostname = "https://cachix.org";
        };
        nix-user-config.content = ''
          extra-access-tokens = github.com=${home.config.sops.placeholder.nix-github-token}
        '';
      };
    };
  };

  sops = {
    secrets = {
      shikanime-age-keys = {
        group = "staff";
        mode = "0400";
        owner = "shikanimedeva";
      };
    }
    // peers.mkSopsA2aSecrets {
      inherit (fleet) hosts;
      sopsFile = ../../../secrets/machine.enc.yaml;
    }
    // peers.mkSopsGatewaySecrets { sopsFile = ../../../secrets/machine.enc.yaml; };
    templates =
      peers.mkSopsA2aTemplates {
        inherit (config.networking) hostName;
        a2aTargets = peers.a2aTargets {
          inherit (fleet) hosts;
          inherit (config.networking) hostName;
        };
        hubTrust = peers.hubTrust {
          inherit (fleet) hosts;
          inherit (config.networking) hostName;
        };
        otherPeers = peers.otherPeers {
          inherit (fleet) hosts;
          inherit (config.networking) hostName;
        };
        owner = "shikanimedeva";
        placeholder = config.sops.placeholder;
      }
      // peers.mkSopsGatewayTemplates {
        owner = "shikanimedeva";
        placeholder = config.sops.placeholder;
      };
  };

  users.users.shikanimedeva = {
    home = "/Users/shikanimedeva";
    name = "shikanimedeva";
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPasiF/noQ4zAhAwxOpmAJrFIHdhqjHGVp1mCByFOiRg"
    ];
  };
}
