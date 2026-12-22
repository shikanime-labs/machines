{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:

with lib;

let
  toDhall = generators.toDhall { };

  peers = pkgs.callPackage ../../nixos/lib/peers.nix { };
  fleet = import ../../nixos/lib/fleet.nix;
in
{
  imports = [
    ../../../modules/home/ai.nix
    ../../../modules/home/base.nix
    ../../../modules/home/cloud.nix
    ../../../modules/home/fontconfig.nix
    ../../../modules/home/ghostty.nix
    ../../../modules/home/helix.nix
    ../../../modules/home/starship.nix
    ../../../modules/home/vcs.nix
    ../../../modules/home/workstation.nix
    ../../../modules/home/zed-editor.nix
  ];

  home.sessionVariables.SSH_AUTH_SOCK = "${config.home.homeDirectory}/Library/Containers/com.bitwarden.desktop/Data/.bitwarden-ssh-agent.sock";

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

  sops.age.keyFile = osConfig.sops.secrets.shikanime-age-keys.path;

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
          hostName = osConfig.networking.hostName;
          inherit (fleet) hosts;
        };

        otherPeers = peers.otherPeers {
          hostName = osConfig.networking.hostName;
          inherit (fleet) hosts;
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
        hostName = osConfig.networking.hostName;
        inherit (fleet) hosts;
      };
      hostName = osConfig.networking.hostName;
      hubTrust = peers.hubTrust {
        hostName = osConfig.networking.hostName;
        inherit (fleet) hosts;
      };
      otherPeers = peers.otherPeers {
        hostName = osConfig.networking.hostName;
        inherit (fleet) hosts;
      };
      placeholder = config.sops.placeholder;
    }
    // peers.mkSopsGatewayTemplates { placeholder = config.sops.placeholder; };
  };

  xdg.configFile."cachix/cachix.dhall".source =
    config.lib.file.mkOutOfStoreSymlink config.sops.templates.cachix-config.path;
}
