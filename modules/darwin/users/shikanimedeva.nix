{
  config,
  lib,
  osConfig,
  ...
}:

with lib;

let
  toDhall = generators.toDhall { };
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

  nix.extraOptions = "!include ${config.sops.templates.nix-user-config.path}";

  sops = {
    age.keyFile = osConfig.sops.secrets."users/shikanimedeva/age-key".path;
    defaultSopsFile = ../../../secrets/shikanime.enc.yaml;
    defaultSopsFormat = "yaml";
    secrets = {
      cachix-token = { };
      nix-github-token = { };
    };
    templates = {
      cachix-config.content = toDhall {
        authToken = config.sops.placeholder.cachix-token;
        hostname = "https://cachix.org";
      };
      nix-user-config.content = ''
        extra-access-tokens = github.com=${config.sops.placeholder.nix-github-token}
      '';
    };
  };

  xdg.configFile."cachix/cachix.dhall".source =
    config.lib.file.mkOutOfStoreSymlink config.sops.templates.cachix-config.path;
}
