{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  clusterPeers = [
    {
      name = "ashira";
      capabilities = [
        "build"
        "build-x86"
        "k8s-follower"
      ];
    }
    {
      name = "fushi";
      capabilities = [
        "build"
        "build-arm"
        "k8s-node"
      ];
    }
    {
      name = "kushira";
      capabilities = [
        "build-x86"
        "k8s-node"
      ];
    }
    {
      name = "manash";
      capabilities = [
        "build"
        "build-x86"
        "k8s-leader"
      ];
    }
    {
      name = "minish";
      capabilities = [
        "build"
        "build-arm"
        "k8s-node"
      ];
    }
    {
      name = "nalsha";
      capabilities = [
        "build"
        "build-x86"
        "k8s-follower"
      ];
    }
    {
      name = "nemishi";
      capabilities = [
        "build"
        "build-arm"
        "k8s-node"
      ];
    }
    {
      name = "sashina";
      capabilities = [
        "build-x86"
        "k8s-node"
      ];
    }
  ];

  workstationPeers = [
    {
      name = "automata";
      capabilities = [
        "command"
        "workstation"
      ];
    }
    {
      name = "nixtar";
      capabilities = [
        "graphical"
        "media"
        "nvidia"
        "k8s-leader"
      ];
      url = "https://nixtar.taila659a.ts.net:9900";
    }
    {
      name = "telsha";
      capabilities = [
        "command"
        "workstation"
        "darwin"
      ];
    }
    {
      name = "ishtar";
      capabilities = [
        "command"
        "workstation"
      ];
    }
  ];

  hubPeers = [
    {
      name = "automata";
      capabilities = [
        "command"
        "workstation"
      ];
      url = "https://a2a.automata.i.shikanime.studio";
    }
  ];

  clusterMesh = mkSelfExcludedPeers clusterPeers;
  meshPeers = mkSelfExcludedPeers (
    builtins.filter (p: builtins.all (h: h.name != p.name) hubPeers) workstationPeers
  );
  isClusterPeer = builtins.any (p: p.name == config.networking.hostName) clusterPeers;
  isHub = builtins.any (p: p.name == config.networking.hostName) hubPeers;
  hubUplink = if isHub then mkSelfExcludedPeers hubPeers else hubPeers;
  a2aTargets =
    if isClusterPeer then
      clusterMesh ++ hubUplink
    else if isHub then
      clusterPeers ++ hubUplink
    else
      meshPeers ++ mkSelfExcludedPeers hubPeers;
  hubTrust = lib.optionals isHub (mkSelfExcludedPeers workstationPeers);

  hermesHonchoPlugin = pkgs.callPackage ../../../pkgs/hermes-plugin-honcho { };
  hermesSecurityPlugin = pkgs.callPackage ../../../pkgs/hermes-plugin-hermes-security { };
  advancedDelegationPlugin = pkgs.callPackage ../../../pkgs/hermes-plugin-advanced-delegation { };
  mcpServePlugin = pkgs.callPackage ../../../pkgs/hermes-plugin-mcp-serve { };

  honchoAi = config.services.hermes-agent.package.python.pkgs.callPackage ../../../pkgs/honcho-ai { };
  mkA2aAgent =
    {
      name,
      capabilities,
      url ? "http://${name}.taila659a.ts.net:9900",
    }:
    {
      inherit capabilities url;
      auth = {
        token = "\${env:A2A_OWN_TOKEN}";
        type = "bearer";
      };
    };

  mkA2aAgents =
    peers: builtins.listToAttrs (map (peer: lib.nameValuePair peer.name (mkA2aAgent peer)) peers);

  mkA2aPeerToken =
    peer: "${peer.name}:${config.sops.placeholder."hermes-agent-a2a-token-${peer.name}"}";

  mkA2aPeerTokens = peers: lib.concatStringsSep "," (map mkA2aPeerToken (lib.unique peers));

  mkA2aTokenSecretName = peer: "hermes-agent-a2a-token-${peer}";

  mkA2aTokenSecrets =
    peers:
    builtins.listToAttrs (
      map (
        peer:
        lib.nameValuePair (mkA2aTokenSecretName peer.name) {
          group = "hermes";
          owner = "hermes";
          restartUnits = [ "hermes-agent.service" ];
          sopsFile = ../../../secrets/machine.enc.yaml;
        }
      ) peers
    );
  mkA2aTrustedPeers = peers: lib.concatStringsSep "," (map (p: p.name) (lib.unique peers));

  mkBotPeers =
    peers:
    builtins.listToAttrs (
      map (peer: lib.nameValuePair peer.name { url = "http://${peer.name}.taila659a.ts.net:8642"; }) peers
    );

  mkPeerApiServerKeyName = peer: "hermes-agent-api-server-key-${peer}";

  mkPeerApiServerKeySecrets =
    peers:
    builtins.listToAttrs (
      map (
        peer:
        lib.nameValuePair (mkPeerApiServerKeyName peer.name) {
          group = "hermes";
          owner = "hermes";
          restartUnits = [ "hermes-agent.service" ];
          sopsFile = ../../../secrets/machine.enc.yaml;
        }
      ) peers
    );

  mkPeerKeyEnvs =
    peers:
    lib.concatStringsSep "\n" (
      map (
        peer:
        let
          secretName = mkPeerApiServerKeyName peer.name;
        in
        "HERMES_PEER_${lib.toUpper peer.name}_KEY=${config.sops.placeholder.${secretName}}"
      ) peers
    );

  mkSelfExcludedPeers = peers: builtins.filter (p: p.name != config.networking.hostName) peers;

  otherPeers = mkSelfExcludedPeers peers;

  peers = clusterPeers ++ workstationPeers;

in
{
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
        config.sops.templates.hermes-agent-env.path
        config.sops.templates.hermes-agent-matrix-env.path
        config.sops.templates.hermes-agent-a2a-env.path
        config.sops.templates.hermes-agent-peer-keys-env.path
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
      extraPlugins = [
        hermesHonchoPlugin
        hermesSecurityPlugin
        advancedDelegationPlugin
        mcpServePlugin
      ];
      extraPythonPackages = [ honchoAi ];
      hermesHomeFiles."honcho.json" = builtins.toJSON {
        baseUrl = "https://honcho.i.shikanime.studio";
        hosts.hermes = {
          aiPeer = "hermes";
          dialecticCadence = 3;
          dialecticReasoningLevel = "low";
          enabled = true;
          observationMode = "directional";
          peerName = config.networking.hostName;
          pinPeerName = false;
          recallMode = "hybrid";
          saveMessages = true;
          sessionStrategy = "per-session";
          workspace = "hermes";
          writeFrequency = "async";
        };
      };
      settings = {
        a2a_agents = mkA2aAgents a2aTargets;
        bot_desktop.auto_start = true;
        bot_peers = mkBotPeers otherPeers;
        browser = {
          executable_path = "${pkgs.chromium}/bin/chromium";
          chromium_args = [
            "--no-sandbox"
            "--disable-gpu"
          ];
        };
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
        display = {
          bell_on_complete = true;
          bell_on_prompt = true;
          busy_input_mode = "steer";
          interface = "tui";
          show_cost = true;
          show_reasoning = true;
          streaming = true;
        };
        matrix = {
          allowed_rooms = [ "#automata:matrix.taila659a.ts.net" ];
          allowed_users = [
            "@admin:matrix.taila659a.ts.net"
            "@shikanime:matrix.taila659a.ts.net"
          ];
        };

        memory.provider = "honcho";

        moa = {
          default_preset = "default";
          presets = {
            broad = {
              reference_models = [
                {
                  model = "deepseek/deepseek-flash-latest";
                  provider = "shikanime";
                }
                {
                  model = "z-ai/glm-5.3-flash";
                  provider = "shikanime";
                }
                {
                  model = "openai/gpt-6-luna";
                  provider = "shikanime";
                }
                {
                  model = "openai/gpt-5.5-mini";
                  provider = "shikanime";
                }
              ];
              aggregator = {
                model = "z-ai/glm-5.4";
                provider = "shikanime";
              };
              enabled = true;
            };
            default = {
              reference_models = [
                {
                  model = "z-ai/glm-5.3-flash";
                  provider = "shikanime";
                }
                {
                  model = "deepseek/deepseek-flash-latest";
                  provider = "shikanime";
                }
                {
                  model = "openai/gpt-6-luna";
                  provider = "shikanime";
                }
              ];
              aggregator = {
                model = "z-ai/glm-5.4";
                provider = "shikanime";
              };
              enabled = true;
              fanout = "user_turn";
            };
          };
        };
        model = {
          base_url = "https://inference.i.shikanime.studio/v1";
          default = "shikanime/auto";
          provider = "custom:shikanime";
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
        platforms.a2a.enabled = true;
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
        providers = {
          shikanime = {
            api = "https://inference.i.shikanime.studio/v1";
            default_model = "shikanime/auto";
            key_env = "SKS_API_KEY";
            session_affinity_header = "x-sks-session-id";
            stale_timeout_seconds = 600;
            transport = "chat_completions";
          };
        };
        sessions = {
          auto_archive = true;
          auto_prune = true;
        };
        stt.local.model = "medium";
        tts.provider = "piper";
        vault.key_storage = "file";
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
    };
  };

  sops = {
    secrets = {
      hermes-agent-a2a-token-automata = {
        group = "hermes";
        owner = "hermes";
        restartUnits = [ "hermes-agent.service" ];
        sopsFile = ../../../secrets/machine.enc.yaml;
      };
      hermes-agent-api-server-key-automata = {
        group = "hermes";
        owner = "hermes";
        restartUnits = [ "hermes-agent.service" ];
        sopsFile = ../../../secrets/machine.enc.yaml;
      };
      hermes-agent-desktop-token = {
        group = "hermes";
        owner = "hermes";
        restartUnits = [ "hermes-agent.service" ];
        sopsFile = ../../../secrets/machine.enc.yaml;
      };
      hermes-agent-matrix-access-token = {
        group = "hermes";
        owner = "hermes";
        restartUnits = [ "hermes-agent.service" ];
      };
      hermes-agent-matrix-recovery-key = {
        group = "hermes";
        mode = "0600";
        owner = "hermes";
        restartUnits = [ "hermes-agent.service" ];
      };
      hermes-agent-sks-api-key = {
        group = "hermes";
        owner = "hermes";
        restartUnits = [ "hermes-agent.service" ];
        sopsFile = ../../../secrets/machine.enc.yaml;
      };
      hermes-agent-github-token = {
        group = "hermes";
        owner = "hermes";
        restartUnits = [ "hermes-agent.service" ];
        sopsFile = ../../../secrets/machine.enc.yaml;
      };
    }
    // (mkA2aTokenSecrets peers)
    // (mkPeerApiServerKeySecrets peers);
    templates = {
      hermes-agent-env = {
        content = ''
          API_SERVER_ENABLED=true
          API_SERVER_KEY=${config.sops.placeholder."${mkPeerApiServerKeyName config.networking.hostName}"}
        '';
      };
      hermes-agent-peer-keys-env = {
        content = toString (mkPeerKeyEnvs otherPeers);
        restartUnits = [ "hermes-agent.service" ];
      };
      hermes-agent-matrix-env = {
        content = ''
          MATRIX_HOMESERVER=https://matrix.taila659a.ts.net/
          MATRIX_ACCESS_TOKEN=${config.sops.placeholder.hermes-agent-matrix-access-token}
          MATRIX_DEVICE_ID=AUTOMATA6O
          MATRIX_E2EE_MODE=required
          MATRIX_HOME_ROOM=#automata:matrix.taila659a.ts.net
          MATRIX_RECOVERY_KEY=${config.sops.placeholder.hermes-agent-matrix-recovery-key}
        '';
        restartUnits = [ "hermes-agent.service" ];
      };
      hermes-agent-providers-env = {
        content = ''
          SKS_API_KEY=${config.sops.placeholder.hermes-agent-sks-api-key}
          GITHUB_TOKEN=${config.sops.placeholder.hermes-agent-github-token}
        '';
        restartUnits = [ "hermes-agent.service" ];
      };
      hermes-agent-desktop-token-env = {
        content = ''
          HERMES_DASHBOARD_SESSION_TOKEN=${config.sops.placeholder.hermes-agent-desktop-token}
        '';
        restartUnits = [ "hermes-agent.service" ];
      };
      hermes-agent-a2a-env = {
        content = ''
          A2A_PORT=9900
          A2A_AGENT_NAME=${config.networking.hostName}
          A2A_OWN_TOKEN=${config.sops.placeholder."${mkA2aTokenSecretName config.networking.hostName}"}
          A2A_PEER_TOKENS=${mkA2aPeerTokens otherPeers}
          A2A_TRUSTED_PEERS=${mkA2aTrustedPeers (a2aTargets ++ hubTrust)}
        '';
        restartUnits = [ "hermes-agent.service" ];
      };
    };
  };
}
