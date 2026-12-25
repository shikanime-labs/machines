{
  config,
  lib,
  identities-lib,
  ...
}:

with lib;

let
  cfg = config.identities;
in
{
  imports = [ ./identities.nix ];

  options.identities.automata = {
    enable = mkEnableOption "the automata identity";

    gh.enable = mkEnableOption "gh login for automata" // {
      default = config.identities.gh.enable;
    };

    git = {
      enable = mkEnableOption "git identity includes for automata" // {
        default = config.identities.git.enable;
      };

      condition = mkOption {
        default = null;
        description = ''
          Optional git include condition, such as `gitpath:<path>`.
        '';
        type = types.nullOr types.str;
      };

      extraConfig = mkOption {
        default = config.identities.git.extraConfig;
        description = ''
          Extra git config merged into the generated identity include.
          Signing settings are fixed by this module and cannot be overridden.
        '';
        type = types.attrs;
      };
    };

    jj = {
      enable = mkEnableOption "Jujutsu identity config for automata" // {
        default = config.identities.jj.enable;
      };

      priority = mkOption {
        default = 20;
        description = ''
          Priority of the generated Jujutsu config file for automata.
        '';
        type = types.int;
      };

      extraConfig = mkOption {
        default = config.identities.jj.extraConfig;
        description = ''
          Extra Jujutsu config merged into the generated identity include.
          Signing settings are fixed by this module and cannot be overridden.
        '';
        type = types.attrs;
      };
    };
  };

  # yohra-operator is the GitHub login (automata taken, formerly yorha-automata);
  # the option and docs stay on the public name automata.
  config = mkIf (cfg.enable && cfg.automata.enable) {
    sops = {
      secrets = {
        automata-github-token = mkIf cfg.automata.gh.enable {
          sopsFile = ../../../secrets/identities/automata.enc.yaml;
        };
        automata-username.sopsFile = ../../../secrets/identities/automata.enc.yaml;
        automata-email.sopsFile = ../../../secrets/identities/automata.enc.yaml;
        automata-name.sopsFile = ../../../secrets/identities/automata.enc.yaml;
        automata-gpg-key.sopsFile = ../../../secrets/identities/automata.enc.yaml;
        automata-ssh-signing-key.sopsFile = ../../../secrets/identities/automata.enc.yaml;
      };

      templates = {
        automata-gh-config = mkIf cfg.automata.gh.enable (
          identities-lib.mkGhConfigTemplate {
            token = config.sops.placeholder.automata-github-token;
            username = config.sops.placeholder.automata-username;
          }
        );

        automata-git-config = mkIf cfg.automata.git.enable (
          identities-lib.mkGitConfigTemplate {
            name = config.sops.placeholder.automata-name;
            email = config.sops.placeholder.automata-email;
            username = config.sops.placeholder.automata-username;
            signingKey = config.sops.secrets.automata-ssh-signing-key.path;
            extraConfig = cfg.automata.git.extraConfig;
          }
        );

        automata-jj-config = mkIf cfg.automata.jj.enable (
          identities-lib.mkJujutsuConfigTemplate {
            name = config.sops.placeholder.automata-name;
            email = config.sops.placeholder.automata-email;
            username = config.sops.placeholder.automata-username;
            signingKey = config.sops.secrets.automata-ssh-signing-key.path;
            extraConfig = cfg.automata.jj.extraConfig;
          }
        );
      };
    };

    programs.git.includes = mkIf cfg.automata.git.enable [
      (
        {
          path = config.lib.file.mkOutOfStoreSymlink config.sops.templates.automata-git-config.path;
        }
        // optionalAttrs (cfg.automata.git.condition != null) { condition = cfg.automata.git.condition; }
      )
    ];

    xdg.configFile."gh/hosts.yml" = mkIf cfg.automata.gh.enable {
      source = config.lib.file.mkOutOfStoreSymlink config.sops.templates.automata-gh-config.path;
    };

    xdg.configFile."jj/conf.d/${toString cfg.automata.jj.priority}-automata.toml" =
      mkIf cfg.automata.jj.enable
        { source = config.lib.file.mkOutOfStoreSymlink config.sops.templates.automata-jj-config.path; };
  };
}
