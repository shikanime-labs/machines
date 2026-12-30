{ lib, pkgs, ... }:

with lib;

let
  gitIni = pkgs.formats.gitIni { };
  toml = pkgs.formats.toml { };
  yaml = pkgs.formats.yaml { };
in
{
  mkGitConfigTemplate =
    {
      email,
      name,
      signingKey,
      username,
    }:
    {
      file = gitIni.generate "${username}-gitconfig" {
        commit.gpgsign = true;
        gpg.format = "ssh";
        user = {
          inherit email name;
          signingkey = signingKey;
        };
      };
    };
  mkGlabConfigTemplate = { hosts, username }: {
    file = yaml.generate "${username}-glabrc" {
      git_protocol = "https";
      hosts = mapAttrs (host: token: {
        inherit token;
        api_host = host;
        api_protocol = "https";
      }) hosts;
    };
  };
  mkJujutsuConfigTemplate =
    {
      email,
      extraConfig ? { },
      name,
      signingKey,
      username,
    }:
    {
      file = toml.generate "${username}-jujutsu-config" (
        recursiveUpdate {
          git.sign-on-push = true;
          remotes.origin.auto-track-bookmarks = "${username}/*";
          signing = {
            backend = "ssh";
            behavior = "own";
            key = signingKey;
          };
          templates.git_push_bookmark = "\"${username}/push-\" ++ change_id.short()";
          user = { inherit email name; };
        } extraConfig
      );
    };
}
