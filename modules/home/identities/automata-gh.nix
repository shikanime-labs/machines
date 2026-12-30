{ config, pkgs, ... }:

let
  identities = pkgs.callPackage ../../lib/identities.nix { };
in
{
  sops = {
    secrets.automata-github-token.sopsFile = ../../../secrets/identities/automata.enc.yaml;
    templates.automata-gh-config = identities.mkGhConfigTemplate {
      token = config.sops.placeholder.automata-github-token;
      username = config.sops.placeholder.automata-username;
    };
  };
  xdg.configFile."gh/hosts.yml".source =
    config.lib.file.mkOutOfStoreSymlink config.sops.templates.automata-gh-config.path;
}
