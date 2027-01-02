{ lib, pkgs, ... }:

with lib;

let
  gitIni = pkgs.formats.gitIni { };
  toml = pkgs.formats.toml { };
  yaml = pkgs.formats.yaml { };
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
  mkSecrets =
    {
      names,
      owner,
      sopsFile,
    }:
    genAttrs names (_: {
      inherit owner sopsFile;
    });
  withOwner = owner: mapAttrs (_: template: template // { inherit owner; });
in
{
  mkAutomataSecrets =
    { owner }:
    mkSecrets {
      inherit owner;
      names = [
        "automata-email"
        "automata-gpg-key"
        "automata-name"
        "automata-ssh-signing-key"
        "automata-username"
      ];
      sopsFile = ../../secrets/identities/automata.enc.yaml;
    };
  mkAutomataTemplates =
    {
      owner,
      placeholder,
      secrets,
    }:
    withOwner owner {
      automata-git-config = mkGitConfigTemplate {
        email = placeholder.automata-email;
        name = placeholder.automata-name;
        signingKey = secrets.automata-ssh-signing-key.path;
        username = placeholder.automata-username;
      };
      automata-jj-config = mkJujutsuConfigTemplate {
        email = placeholder.automata-email;
        name = placeholder.automata-name;
        signingKey = secrets.automata-ssh-signing-key.path;
        username = placeholder.automata-username;
      };
    };
  mkGouvSecrets =
    { owner }:
    mkSecrets {
      inherit owner;
      names = [
        "gouv-cpin-gitlab-host"
        "gouv-cpin-gitlab-token"
        "gouv-cpin-hp-gitlab-host"
        "gouv-cpin-hp-gitlab-token"
        "gouv-email"
        "gouv-gpg-key"
        "gouv-name"
        "gouv-ssh-signing-key"
        "gouv-username"
      ];
      sopsFile = ../../secrets/identities/gouv.enc.yaml;
    };
  mkGouvTemplates =
    {
      homeDirectory,
      owner,
      placeholder,
      secrets,
    }:
    withOwner owner {
      gouv-git-config = mkGitConfigTemplate {
        email = placeholder.gouv-email;
        name = placeholder.gouv-name;
        signingKey = secrets.gouv-ssh-signing-key.path;
        username = placeholder.gouv-username;
      };
      gouv-glab-config = mkGlabConfigTemplate {
        hosts = {
          ${placeholder.gouv-cpin-gitlab-host} = placeholder.gouv-cpin-gitlab-token;
          ${placeholder.gouv-cpin-hp-gitlab-host} = placeholder.gouv-cpin-hp-gitlab-token;
        };
        username = placeholder.gouv-username;
      };
      gouv-jj-config = mkJujutsuConfigTemplate {
        email = placeholder.gouv-email;
        extraConfig."--when".repositories = [ "${homeDirectory}/Projects/Repos/github.com/cloud-pi-native" ];
        name = placeholder.gouv-name;
        signingKey = secrets.gouv-ssh-signing-key.path;
        username = placeholder.gouv-username;
      };
    };
  mkShikanimeSecrets =
    { owner }:
    mkSecrets {
      inherit owner;
      names = [
        "shikanime-email"
        "shikanime-gitlab-token"
        "shikanime-gpg-key"
        "shikanime-name"
        "shikanime-ssh-signing-key"
        "shikanime-username"
      ];
      sopsFile = ../../secrets/identities/shikanime.enc.yaml;
    };
  mkShikanimeTemplates =
    {
      owner,
      placeholder,
      secrets,
    }:
    withOwner owner {
      shikanime-git-config = mkGitConfigTemplate {
        email = placeholder.shikanime-email;
        name = placeholder.shikanime-name;
        signingKey = secrets.shikanime-ssh-signing-key.path;
        username = placeholder.shikanime-username;
      };
      shikanime-glab-config = mkGlabConfigTemplate {
        hosts."gitlab.com" = placeholder.shikanime-gitlab-token;
        username = placeholder.shikanime-username;
      };
      shikanime-jj-config = mkJujutsuConfigTemplate {
        email = placeholder.shikanime-email;
        name = placeholder.shikanime-name;
        signingKey = secrets.shikanime-ssh-signing-key.path;
        username = placeholder.shikanime-username;
      };
    };
}
