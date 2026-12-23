{ lib, ... }:

with lib;

let
  toDhall = generators.toDhall { };
in
{
  home-manager.users.shika = { config, osConfig, ... }: {
    imports = [
      ../../../modules/home/base.nix
      ../../../modules/home/cloud.nix
      ../../../modules/home/fontconfig.nix
      ../../../modules/home/ghostty.nix
      ../../../modules/home/graphical.nix
      ../../../modules/home/helix.nix
      ../../../modules/home/niri.nix
      ../../../modules/home/starship.nix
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
      ghstack.enable = true;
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
      bash.enable = true;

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

  sops.secrets.shikanime-age-keys = {
    group = "users";
    mode = "0400";
    owner = "shika";
  };

  users.users.shika = {
    extraGroups = [
      "audio"
      "plugdev"
      "video"
      "wheel"
    ];
    home = "/home/shika";
    initialHashedPassword = "$y$j9T$3nIVNUGT/i3/bS3kiaDC7.$KgHv3Ld.O989KuqPTkJlSHq4Uq47eLVES6mL2Vlo324";
    isNormalUser = true;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPasiF/noQ4zAhAwxOpmAJrFIHdhqjHGVp1mCByFOiRg"
    ];
  };
}
