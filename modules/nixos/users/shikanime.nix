{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  identities = pkgs.callPackage ../../lib/identities.nix { };
  peers = pkgs.callPackage ../../lib/peers.nix { };
  toDhall = generators.toDhall { };
in
{
  home-manager.users.shikanime = { config, osConfig, ... }: {
    imports = [
      ../../../modules/home/ai.nix
      ../../../modules/home/base.nix
      ../../../modules/home/cloud.nix
      ../../../modules/home/fontconfig.nix
      ../../../modules/home/ghostty.nix
      ../../../modules/home/graphical.nix
      ../../../modules/home/helix.nix
      ../../../modules/home/identities/gouv.nix
      ../../../modules/home/identities/shikanime.nix
      ../../../modules/home/starship.nix
      ../../../modules/home/vcs.nix
      ../../../modules/home/workstation.nix
      ../../../modules/home/zed-editor.nix
    ];
    home.sessionVariables.SSH_AUTH_SOCK = "${config.home.homeDirectory}/.bitwarden-ssh-agent.sock";
    nix.extraOptions = "!include ${config.sops.templates.nix-user-config.path}";
    programs.hermes-agent = {
      desktop.enable = true;
      enable = true;
    };
    services.hermes-agent.settings = {
      fallback_providers = [
        {
          model = "shikanime/mesh-auto";
          provider = "shikanime";
        }
        {
          model = "shikanime/free-auto";
          provider = "shikanime";
        }
      ];
      local_runtime.enabled = true;
      model.default = "shikanime/flash-auto";
      terminal.cwd = config.home.homeDirectory;
    };
    sops = {
      age.keyFile = osConfig.sops.secrets.shikanime-age-keys.path;
      defaultSopsFile = ../../../secrets/users/shikanime/home.enc.yaml;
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
  };
  services.displayManager.dux-greeter.configFiles = [
    "${pkgs.writeTextDir "session.json" config.home-manager.users.shikanime.sops.templates.dms-session.content}/session.json"
    "${pkgs.writeTextDir "settings.json" config.home-manager.users.shikanime.sops.templates.dms-settings.content}/settings.json"
  ];
  sops = {
    secrets = {
      hermes-agent-inference-api-key = {
        restartUnits = [ "home-manager-shikanime.service" ];
        sopsFile = ../../../secrets/shared/machine.enc.yaml;
      };
      shikanime-age-keys = {
        group = "users";
        mode = "0400";
        owner = "shikanime";
      };
      shikanime-hashed-password = {
        key = "hashed-password";
        neededForUsers = true;
        sopsFile = ../../../secrets/users/shikanime/login.enc.yaml;
      };
    }
    // identities.mkGouvSecrets { owner = "shikanime"; }
    // identities.mkShikanimeSecrets { owner = "shikanime"; };
    templates =
      identities.mkGouvTemplates {
        inherit (config.sops) placeholder secrets;
        homeDirectory = config.users.users.shikanime.home;
        owner = "shikanime";
      }
      // identities.mkShikanimeTemplates {
        inherit (config.sops) placeholder secrets;
        owner = "shikanime";
      }
      // peers.mkHermesEnvTemplates {
        inherit (config.sops) placeholder;
        owner = "shikanime";
      };
  };
  users.users.shikanime = {
    extraGroups = [
      "audio"
      "gamemode"
      "plugdev"
      "video"
      "wheel"
    ];
    hashedPasswordFile = config.sops.secrets.shikanime-hashed-password.path;
    home = "/home/shikanime";
    isNormalUser = true;
    linger = true;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPasiF/noQ4zAhAwxOpmAJrFIHdhqjHGVp1mCByFOiRg"
    ];
  };
}
