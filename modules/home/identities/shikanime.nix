{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  identities = pkgs.callPackage ../../lib/identities.nix { };
in
{
  programs.git.includes = mkBefore [
    { path = config.lib.file.mkOutOfStoreSymlink config.sops.templates.shikanime-git-config.path; }
  ];
  sops = {
    secrets = {
      shikanime-email.sopsFile = ../../../secrets/identities/shikanime.enc.yaml;
      shikanime-gitlab-token.sopsFile = ../../../secrets/identities/shikanime.enc.yaml;
      shikanime-gpg-key.sopsFile = ../../../secrets/identities/shikanime.enc.yaml;
      shikanime-name.sopsFile = ../../../secrets/identities/shikanime.enc.yaml;
      shikanime-ssh-signing-key.sopsFile = ../../../secrets/identities/shikanime.enc.yaml;
      shikanime-username.sopsFile = ../../../secrets/identities/shikanime.enc.yaml;
    };
    templates = {
      shikanime-git-config = identities.mkGitConfigTemplate {
        email = config.sops.placeholder.shikanime-email;
        name = config.sops.placeholder.shikanime-name;
        signingKey = config.sops.secrets.shikanime-ssh-signing-key.path;
        username = config.sops.placeholder.shikanime-username;
      };
      shikanime-glab-config = identities.mkGlabConfigTemplate {
        hosts."gitlab.com" = config.sops.placeholder.shikanime-gitlab-token;
        username = config.sops.placeholder.shikanime-username;
      };
      shikanime-jj-config = identities.mkJujutsuConfigTemplate {
        email = config.sops.placeholder.shikanime-email;
        name = config.sops.placeholder.shikanime-name;
        signingKey = config.sops.secrets.shikanime-ssh-signing-key.path;
        username = config.sops.placeholder.shikanime-username;
      };
    };
  };
  xdg.configFile = {
    "glab-cli/shikanime/config.yml" = {
      force = true;
      source = config.lib.file.mkOutOfStoreSymlink config.sops.templates.shikanime-glab-config.path;
    };
    "jj/conf.d/10-shikanime.toml".source =
      config.lib.file.mkOutOfStoreSymlink config.sops.templates.shikanime-jj-config.path;
  };
}
