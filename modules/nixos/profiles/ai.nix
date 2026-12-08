{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  # The host's operator user (modules/nixos/users/operator-*.nix) owns this
  # profile's hermes secrets; derived from the user set instead of an option.
  operator =
    let
      ops = lib.filter (lib.hasPrefix "operator-") (lib.attrNames config.users.users);
    in
    lib.head ops;

in
{
  config = {
    networking.firewall.allowedTCPPorts = [
      9900
      8642
    ];

    programs.nix-ld = {
      enable = true;
      libraries = [
        pkgs.stdenv.cc.cc.lib
        pkgs.zlib
      ];
    };

    services = {
      cua-driver.enable = true;

      hermes-agent = {
        enable = true;
        workingDirectory = "/var/lib/hermes";
        addToSystemPackages = true;
        environment.XDG_DATA_DIRS = "/etc/profiles/per-user/hermes/share";
        environmentFiles = [
          config.sops.templates.hermes-agent-matrix-env.path
          config.sops.templates.hermes-agent-providers-env.path
          config.sops.templates.hermes-agent-desktop-token-env.path
        ];
        extraPackages = with pkgs; [
          agent-browser
          curl
          ffmpeg
          gh
          git
          kubectl
          nodejs
          yarn
          tigervnc
          xfwm4
          xfce4-panel
          xfdesktop
          xfce4-settings
          xfce4-terminal
          dbus
          setxkbmap
          xauth
          xdpyinfo
          xprop
          xset
          xsetroot
          gnome-themes-extra
          papirus-icon-theme
          dejavu_fonts.minimal
        ];
        hermesHomeFiles."honcho.json" = builtins.toJSON {
          baseUrl = "https://honcho.i.shikanime.studio";
          hosts.hermes = {
            peerName = config.networking.hostName;
            aiPeer = "hermes";
            workspace = "hermes";
            observationMode = "directional";
            writeFrequency = "async";
            recallMode = "hybrid";
            dialecticCadence = 3;
            sessionStrategy = "per-session";
            enabled = true;
            saveMessages = true;
            dialecticReasoningLevel = "low";
            pinPeerName = false;
          };
        };
        settings = {
          agent.reasoning_effort = "max";

          browser = {
            executable_path = "${pkgs.chromium}/bin/chromium";
            chromium_args = [
              "--no-sandbox"
              "--disable-gpu"
            ];
          };
          bot_desktop.auto_start = true;
          context.engine = "lcm";
          skills.auto_load = [ "sks-context" ];
          curator = {
            consolidate = true;
            prune_builtins = true;
          };
          dashboard.oauth.self_hosted = {
            client_id = "hermes-agent";
            issuer = "https://accounts.i.shikanime.studio";
            scopes = "openid profile email offline_access";
          };

          discord = {
            approval_mentions = true;
            missed_message_backfill.enabled = true;
          };

          providers = {
            shikanime = {
              api = "https://inference.i.shikanime.studio/v1";
              transport = "chat_completions";
              key_env = "SKS_API_KEY";
              session_affinity_header = "x-sks-session-id";
              default_model = "shikanime/auto";
            };
          };
          matrix = {
            allowed_rooms = [ "#automata:matrix.taila659a.ts.net" ];
            allowed_users = [
              "@admin:matrix.taila659a.ts.net"
              "@shikanime:matrix.taila659a.ts.net"
            ];
          };
          memory.provider = "honcho";
          sessions = {
            auto_archive = true;
            auto_prune = true;
          };
          model = {
            default = "shikanime/auto";
            provider = "custom:shikanime";
            base_url = "https://inference.i.shikanime.studio/v1";
          };
          display = {
            bell_on_complete = true;
            bell_on_prompt = true;
            busy_input_mode = "steer";
            interface = "tui";
            show_cost = true;
            show_reasoning = true;
            streaming = true;
          };
          platform_toolsets = {
            cli = [
              "hermes-cli"
              "a2a"
              "kanban"
            ];
            matrix = [
              "hermes-matrix"
              "a2a"
              "kanban"
            ];
            api_server = [
              "hermes-api-server"
              "a2a"
              "kanban"
            ];
          };
          plugins.enabled = [
            "advanced-delegation"
            "disk-cleanup"
            "hermes-lcm"
            "hermes-mobile-app-connector"
            "hermes-security"
            "honcho"
            "mcp-serve"
            "memory-wiki"
            "platforms/a2a-platform"
            "ponytail"
            "platforms/matrix"
            "security-guidance"
          ];
          privacy.redact_pii = true;
          moa = {
            default_preset = "default";
            presets = {
              broad = {
                reference_models = [
                  {
                    provider = "shikanime";
                    model = "deepseek/deepseek-flash-latest";
                  }
                  {
                    provider = "shikanime";
                    model = "z-ai/glm-5.3-flash";
                  }
                  {
                    provider = "shikanime";
                    model = "openai/gpt-6-luna";
                  }
                  {
                    provider = "shikanime";
                    model = "openai/gpt-5.5-mini";
                  }
                ];
                aggregator = {
                  provider = "shikanime";
                  model = "z-ai/glm-5.4";
                };
                enabled = true;
              };
              default = {
                reference_models = [
                  {
                    provider = "shikanime";
                    model = "z-ai/glm-5.3-flash";
                  }
                  {
                    provider = "shikanime";
                    model = "deepseek/deepseek-flash-latest";
                  }
                  {
                    provider = "shikanime";
                    model = "openai/gpt-6-luna";
                  }
                ];
                aggregator = {
                  provider = "shikanime";
                  model = "z-ai/glm-5.4";
                };
                enabled = true;
                fanout = "user_turn";
              };
            };
          };
          stt.local.model = "medium";
          tts.provider = "piper";
          webapp.enabled = true;
        };
        extraDependencyGroups = [
          "anthropic"
          "computer-use"
          "matrix"
          "messaging"
          "piper"
          "voice"
        ];
        backend = {
          mode = "dashboard";
          sessionTokenFile = config.sops.secrets.hermes-agent-desktop-token.path;
        };
      };
    };

    sops = {
      secrets = {
        hermes-agent-desktop-token = {
          sopsFile = ../../../secrets/machine.enc.yaml;
          group = "users";
          owner = operator;
        };
        hermes-agent-matrix-access-token = {
          group = "users";
          owner = operator;
        };
        hermes-agent-matrix-recovery-key = {
          group = "users";
          owner = operator;
          mode = "0600";
        };
        hermes-agent-sks-api-key = {
          sopsFile = ../../../secrets/machine.enc.yaml;
          group = "users";
          owner = operator;
        };
        hermes-agent-github-token = {
          sopsFile = ../../../secrets/machine.enc.yaml;
          group = "users";
          owner = operator;
        };
      };
      templates = {
        hermes-agent-matrix-env = {
          content = ''
            MATRIX_HOMESERVER=https://matrix.taila659a.ts.net/
            MATRIX_ACCESS_TOKEN=${config.sops.placeholder.hermes-agent-matrix-access-token}
            MATRIX_DEVICE_ID=AUTOMATA6O
            MATRIX_E2EE_MODE=required
            MATRIX_HOME_ROOM=#automata:matrix.taila659a.ts.net
            MATRIX_RECOVERY_KEY=${config.sops.placeholder.hermes-agent-matrix-recovery-key}
          '';
        };
        hermes-agent-providers-env = {
          content = ''
            SKS_API_KEY=${config.sops.placeholder.hermes-agent-sks-api-key}
            GITHUB_TOKEN=${config.sops.placeholder.hermes-agent-github-token}
          '';
        };
        hermes-agent-desktop-token-env = {
          content = ''
            HERMES_DASHBOARD_SESSION_TOKEN=${config.sops.placeholder.hermes-agent-desktop-token}
          '';
        };
      };
      hermes-agent-managed-env = {
        content = ''
          SKS_API_KEY=${config.sops.placeholder.hermes-agent-sks-api-key}
        '';
        group = "hermes";
        mode = "0640";
        owner = "root";
        path = "/etc/hermes/.env";
        restartUnits = [ "hermes-agent.service" ];
      };
    };
    sops.age.keyFile = "/var/lib/sops-nix/key.txt";
    users.groups.hermes = { };
  };

  systemd.tmpfiles.rules = [ "d /etc/hermes 0755 root root - -" ];
}
