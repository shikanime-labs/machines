{ lib, ... }:

with lib;

let
  toDhall = generators.toDhall { };
in
{
  home-manager.users.shikanime = { config, osConfig, ... }: {
    imports = [
      ../../../modules/home/cloud.nix
      ../../../modules/home/fontconfig.nix
      ../../../modules/home/ghostty.nix
      ../../../modules/home/graphical.nix
      ../../../modules/home/vcs.nix
      ../../../modules/home/workstation.nix
      ../../../modules/home/zed-editor.nix
    ];
    home.sessionVariables.SSH_AUTH_SOCK = "${config.home.homeDirectory}/.bitwarden-ssh-agent.sock";
    identities = {
      automata = {
        enable = true;
        git.condition = "gitpath:${config.home.homeDirectory}/Source/Repos/github.com/yorha-automata";
        jj.extraConfig."--when".repositories = [
          "${config.home.homeDirectory}/Source/Repos/github.com/yorha-automata"
        ];
      };
      enable = true;
      glab.enable = true;
      gouv = {
        enable = true;
        git.condition = "gitpath:${config.home.homeDirectory}/Source/Repos/github.com/cloud-pi-native";
        jj.extraConfig."--when".repositories = [
          "${config.home.homeDirectory}/Source/Repos/github.com/cloud-pi-native"
        ];
      };
      shikanime.enable = true;
    };
    nix.extraOptions = "!include ${config.sops.templates.nix-user-config.path}";
    programs = {
      hermes-agent = {
        desktop.enable = true;
        enable = true;
      };
    };
    sops = {
      age.keyFile = osConfig.sops.secrets.shikanime-age-keys.path;
      defaultSopsFile = ../../../secrets/shikanime.enc.yaml;
      defaultSopsFormat = "yaml";
      secrets.cachix-token = { };
      secrets.nix-github-token = { };
      templates.cachix-config.content = toDhall {
        authToken = config.sops.placeholder.cachix-token;
        hostname = "https://cachix.org";
      };
      templates.nix-user-config.content = ''
        extra-access-tokens = github.com=${config.sops.placeholder.nix-github-token}
      '';
    };
    xdg.configFile."cachix/cachix.dhall".source =
      config.lib.file.mkOutOfStoreSymlink config.sops.templates.cachix-config.path;
  };
  services.displayManager.dux-greeter.configHome = "/home/shikanime";
  sops.secrets.shikanime-age-keys = {
    group = "users";
    mode = "0400";
    owner = "shikanime";
  };
  users.users.shikanime.extraGroups = [
    "audio"
    "plugdev"
    "video"
  ];
}
