{
  config,
  lib,
  osConfig,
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

  fleetPeers = mkSelfExcludedPeers hubPeers;

  meshPeers = mkSelfExcludedPeers (
    builtins.filter (p: builtins.all (h: h.name != p.name) hubPeers) workstationPeers
  );

  hermesHonchoPlugin =
    config.services.hermes-agent.package.python.pkgs.callPackage ../../pkgs/hermes-plugin-honcho
      { };

  hermesLcmPlugin = pkgs.callPackage ../../pkgs/hermes-plugin-lcm { };
  hermesMobilePlugin = pkgs.callPackage ../../pkgs/hermes-plugin-hermes-mobile-app-connector { };
  honchoAi = config.services.hermes-agent.package.python.pkgs.callPackage ../../pkgs/honcho-ai { };
  lspBackends = with pkgs; [
    astro-language-server
    bash-language-server
    beamPackages.elixir-ls
    clang-tools
    clojure-lsp
    dart
    dockerfile-language-server
    gleam
    gopls
    haskell-language-server
    intelephense
    jdt-language-server
    kotlin-language-server
    lua-language-server
    nixd
    ocamlPackages.ocaml-lsp
    powershell
    prisma_7
    pyright
    shellcheck
    svelte-language-server
    terraform-ls
    typescript-language-server
    vue-language-server
    yaml-language-server
    zls
  ];

  memoryWikiPlugin = pkgs.callPackage ../../pkgs/hermes-plugin-memory-wiki { };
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
        lib.nameValuePair (mkA2aTokenSecretName peer.name) { sopsFile = ../../secrets/machine.enc.yaml; }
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
        lib.nameValuePair (mkPeerApiServerKeyName peer.name) { sopsFile = ../../secrets/machine.enc.yaml; }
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

  mkSelfExcludedPeers = peers: builtins.filter (p: p.name != osConfig.networking.hostName) peers;

  peers = clusterPeers ++ workstationPeers;

  ponytailPlugin = pkgs.callPackage ../../pkgs/hermes-plugin-ponytail { };

  powershellEditorServices = pkgs.powershell-editor-services;
in
{
  services.hermes-agent = {
    enable = true;

    environmentFiles = [
      config.sops.templates.hermes-agent-env.path
      config.sops.templates.hermes-agent-a2a-env.path
      config.sops.templates.hermes-agent-peer-keys-env.path
      config.sops.templates.hermes-agent-providers-env.path
      config.sops.templates.hermes-agent-desktop-token-env.path
    ];

    gateway.enable = true;

    extraPlugins = [
      hermesLcmPlugin
      hermesMobilePlugin
      memoryWikiPlugin
      ponytailPlugin
    ];
    extraPythonPackages = [
      honchoAi
      hermesHonchoPlugin
    ];
    extraPackages =
      with pkgs;
      [
        agent-browser
        curl
        gh
        git
        nodejs
        yarn
      ]
      ++ lspBackends;

    extraDependencyGroups = [
      "anthropic"
      "computer-use"
      "messaging"
    ];

    settings = {
      context.engine = "lcm";
      webapp.enabled = true;
      skills.auto_load = [ "sks-context" ];
      curator = {
        consolidate = true;
        prune_builtins = true;
      };

      # Secret manager posture: vaultwarden implements the Bitwarden Password
      # Manager protocol (`bw`), not Secrets Manager (bws) — the bws source
      # stays off. The generic command source is the supported substitute:
      # a darwin-gated helper reading the base64-encoded KEY=VALUE blob from
      # the login keychain.
      secrets.bitwarden.enabled = false;
      secrets.command = lib.optionalAttrs pkgs.stdenv.isDarwin {
        command = "security find-generic-password -a hermes-agent -s hermes-secrets -w | base64 -d";
        enabled = true;
      };

      dashboard.oauth.self_hosted = {
        client_id = "hermes-agent";
        issuer = "https://accounts.i.shikanime.studio";
      };

      discord = {
        approval_mentions = true;
        missed_message_backfill.enabled = true;
      };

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

      memory.provider = "honcho";

      sessions = {
        auto_archive = true;
        auto_prune = true;
      };

      model = {
        base_url = "https://inference.i.shikanime.studio/v1";
        default = "z-ai/glm-5.4";
        provider = "custom:shikanime";
      };

      fallback_providers = [
        {
          model = "z-ai/glm-5.3-flash";
          provider = "shikanime";
        }
        {
          model = "shikanime/auto";
          provider = "shikanime";
        }
      ];

      display = {
        bell_on_complete = true;
        bell_on_prompt = true;
        busy_input_mode = "steer";
        interface = "tui";
        show_cost = true;
        show_reasoning = true;
        streaming = true;
      };

      platforms.a2a.enabled = true;

      a2a_agents = mkA2aAgents (meshPeers ++ fleetPeers);

      bot_peers = mkBotPeers fleetPeers;

      platform_toolsets = {
        cli = [
          "hermes-cli"
          "a2a"
          "kanban"
        ];
        api_server = [
          "hermes-api-server"
          "a2a"
          "kanban"
        ];
      };

      plugins = {
        enabled = [
          "disk-cleanup"
          "hermes-lcm"
          "hermes-mobile-app-connector"
          "honcho"
          "memory-wiki"
          "platforms/a2a-platform"
          "ponytail"
          "security-guidance"
        ];
        entries = {
          hermes-lcm.allow_tool_override = true;
          ponytail.allow_tool_override = true;
        };
      };

      lsp.servers.powershell.command = [ "${powershellEditorServices}/lib/powershell-editor-services" ];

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
    };
  };

  sops = {
    secrets = {
      hermes-agent-desktop-token.sopsFile = ../../secrets/machine.enc.yaml;
      hermes-agent-github-token.sopsFile = ../../secrets/machine.enc.yaml;
      hermes-agent-sks-api-key.sopsFile = ../../secrets/machine.enc.yaml;
    }
    // (mkA2aTokenSecrets peers)
    // (mkPeerApiServerKeySecrets peers);

    templates = {
      hermes-agent-env.content = ''
        API_SERVER_ENABLED=true
        API_SERVER_KEY=${config.sops.placeholder."${mkPeerApiServerKeyName osConfig.networking.hostName}"}
      '';
      hermes-agent-providers-env.content = ''
        SKS_API_KEY=${config.sops.placeholder.hermes-agent-sks-api-key}
        GITHUB_TOKEN=${config.sops.placeholder.hermes-agent-github-token}
      '';
      hermes-agent-desktop-token-env.content = ''
        HERMES_DASHBOARD_SESSION_TOKEN=${config.sops.placeholder.hermes-agent-desktop-token}
      '';
      hermes-agent-a2a-env.content = ''
        A2A_PORT=9900
        A2A_AGENT_NAME=${osConfig.networking.hostName}
        A2A_OWN_TOKEN=${config.sops.placeholder."${mkA2aTokenSecretName osConfig.networking.hostName}"}
        A2A_PEER_TOKENS=${mkA2aPeerTokens (meshPeers ++ fleetPeers)}
        A2A_TRUSTED_PEERS=${mkA2aTrustedPeers (meshPeers ++ fleetPeers)}
      '';
      hermes-agent-peer-keys-env.content = toString (mkPeerKeyEnvs (meshPeers ++ fleetPeers));
    };
  };
}
