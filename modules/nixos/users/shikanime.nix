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
    nix.extraOptions = "!include ${osConfig.sops.templates.nix-user-config.path}";
    programs.hermes-agent = {
      desktop.enable = true;
      enable = true;
    };
    services.hermes-agent.settings = {
      fallback_providers = [
        {
          model = "shikanime/mesh-auto:vision";
          provider = "shikanime";
        }
        {
          model = "shikanime/free-auto:vision";
          provider = "shikanime";
        }
      ];
      local_runtime.enabled = true;
      model.default = "shikanime/flash-auto:vision";
      terminal.cwd = config.home.homeDirectory;
    };
    xdg.configFile."cachix/cachix.dhall".source =
      config.lib.file.mkOutOfStoreSymlink osConfig.sops.templates.cachix-config.path;
  };
  services.displayManager.dux-greeter.configFiles = [
    "${
      pkgs.writeTextDir "session.json"
        config.home-manager.users.shikanime.xdg.dataFile."dux-shell/session.json".text
    }/session.json"
    "${
      pkgs.writeTextDir "settings.json"
        config.home-manager.users.shikanime.xdg.dataFile."dux-shell/settings.json".text
    }/settings.json"
  ];
  sops = {
    secrets = {
      cachix-token = {
        owner = "shikanime";
        sopsFile = ../../../secrets/users/shikanime/home.enc.yaml;
      };
      hermes-agent-inference-api-key = {
        restartUnits = [ "home-manager-shikanime.service" ];
        sopsFile = ../../../secrets/shared/machine.enc.yaml;
      };
      nix-github-token = {
        owner = "shikanime";
        sopsFile = ../../../secrets/users/shikanime/home.enc.yaml;
      };
      shikanime-hashed-password = {
        key = "hashed-password";
        neededForUsers = true;
        sopsFile = ../../../secrets/users/shikanime/login.enc.yaml;
      };
    }
    // identities.mkGouvSecrets { owner = "shikanime"; }
    // identities.mkShikanimeSecrets { owner = "shikanime"; };
    templates = {
      cachix-config = {
        content = toDhall {
          authToken = config.sops.placeholder.cachix-token;
          hostname = "https://cachix.org";
        };
        owner = "shikanime";
      };
      nix-user-config = {
        content = ''
          extra-access-tokens = github.com=${config.sops.placeholder.nix-github-token}
        '';
        owner = "shikanime";
      };
    }
    // identities.mkGouvTemplates {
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
