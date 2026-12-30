{ config, pkgs, ... }:

let
  identities = pkgs.callPackage ../../lib/identities.nix { };
in
{
  programs.git.includes = [
    {
      condition = "gitdir:${config.home.homeDirectory}/Source/Repos/github.com/cloud-pi-native/";
      path = config.lib.file.mkOutOfStoreSymlink config.sops.templates.gouv-git-config.path;
    }
  ];
  sops = {
    secrets = {
      gouv-cpin-gitlab-host.sopsFile = ../../../secrets/identities/gouv.enc.yaml;
      gouv-cpin-gitlab-token.sopsFile = ../../../secrets/identities/gouv.enc.yaml;
      gouv-cpin-hp-gitlab-host.sopsFile = ../../../secrets/identities/gouv.enc.yaml;
      gouv-cpin-hp-gitlab-token.sopsFile = ../../../secrets/identities/gouv.enc.yaml;
      gouv-email.sopsFile = ../../../secrets/identities/gouv.enc.yaml;
      gouv-gpg-key.sopsFile = ../../../secrets/identities/gouv.enc.yaml;
      gouv-name.sopsFile = ../../../secrets/identities/gouv.enc.yaml;
      gouv-ssh-signing-key.sopsFile = ../../../secrets/identities/gouv.enc.yaml;
      gouv-username.sopsFile = ../../../secrets/identities/gouv.enc.yaml;
    };
    templates = {
      gouv-git-config = identities.mkGitConfigTemplate {
        email = config.sops.placeholder.gouv-email;
        name = config.sops.placeholder.gouv-name;
        signingKey = config.sops.secrets.gouv-ssh-signing-key.path;
        username = config.sops.placeholder.gouv-username;
      };
      gouv-glab-config = identities.mkGlabConfigTemplate {
        hosts = {
          ${config.sops.placeholder.gouv-cpin-gitlab-host} = config.sops.placeholder.gouv-cpin-gitlab-token;
          ${config.sops.placeholder.gouv-cpin-hp-gitlab-host} =
            config.sops.placeholder.gouv-cpin-hp-gitlab-token;
        };
        username = config.sops.placeholder.gouv-username;
      };
      gouv-jj-config = identities.mkJujutsuConfigTemplate {
        email = config.sops.placeholder.gouv-email;
        extraConfig."--when".repositories = [
          "${config.home.homeDirectory}/Source/Repos/github.com/cloud-pi-native"
        ];
        name = config.sops.placeholder.gouv-name;
        signingKey = config.sops.secrets.gouv-ssh-signing-key.path;
        username = config.sops.placeholder.gouv-username;
      };
    };
  };
  xdg.configFile = {
    "glab-cli/gouv/config.yml" = {
      force = true;
      source = config.lib.file.mkOutOfStoreSymlink config.sops.templates.gouv-glab-config.path;
    };
    "jj/conf.d/20-gouv.toml".source =
      config.lib.file.mkOutOfStoreSymlink config.sops.templates.gouv-jj-config.path;
  };
}
