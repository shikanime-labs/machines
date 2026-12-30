{ config, pkgs, ... }:

let
  identities = pkgs.callPackage ../../lib/identities.nix { };
in
{
  programs.git.includes = [
    {
      condition = "gitpath:${config.home.homeDirectory}/Source/Repos/github.com/yorha-automata";
      path = config.lib.file.mkOutOfStoreSymlink config.sops.templates.automata-git-config.path;
    }
  ];
  sops = {
    secrets = {
      automata-email.sopsFile = ../../../secrets/identities/automata.enc.yaml;
      automata-gpg-key.sopsFile = ../../../secrets/identities/automata.enc.yaml;
      automata-name.sopsFile = ../../../secrets/identities/automata.enc.yaml;
      automata-ssh-signing-key.sopsFile = ../../../secrets/identities/automata.enc.yaml;
      automata-username.sopsFile = ../../../secrets/identities/automata.enc.yaml;
    };
    templates = {
      automata-git-config = identities.mkGitConfigTemplate {
        email = config.sops.placeholder.automata-email;
        name = config.sops.placeholder.automata-name;
        signingKey = config.sops.secrets.automata-ssh-signing-key.path;
        username = config.sops.placeholder.automata-username;
      };
      automata-jj-config = identities.mkJujutsuConfigTemplate {
        email = config.sops.placeholder.automata-email;
        extraConfig."--when".repositories = [
          "${config.home.homeDirectory}/Source/Repos/github.com/yorha-automata"
        ];
        name = config.sops.placeholder.automata-name;
        signingKey = config.sops.secrets.automata-ssh-signing-key.path;
        username = config.sops.placeholder.automata-username;
      };
    };
  };
  xdg.configFile."jj/conf.d/20-automata.toml".source =
    config.lib.file.mkOutOfStoreSymlink config.sops.templates.automata-jj-config.path;
}
