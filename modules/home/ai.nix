{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:

with lib;

let
  advancedDelegation =
    config.services.hermes-agent.package.python.pkgs.callPackage
      ../../pkgs/hermes-agent-plugins-advanced-delegation
      { };
  google =
    config.services.hermes-agent.package.python.pkgs.callPackage ../../pkgs/hermes-agent-plugins-google
      { };
  honchoAi = config.services.hermes-agent.package.python.pkgs.callPackage ../../pkgs/honcho-ai { };
  json = pkgs.formats.json { };
  memoryWiki =
    config.services.hermes-agent.package.python.pkgs.callPackage
      ../../pkgs/hermes-agent-plugins-memory-wiki
      { };
  obsidian =
    config.services.hermes-agent.package.python.pkgs.callPackage
      ../../pkgs/hermes-agent-plugins-obsidian
      { };
  peers = pkgs.callPackage ../lib/peers.nix { };
  proofFinder =
    config.services.hermes-agent.package.python.pkgs.callPackage
      ../../pkgs/hermes-agent-plugins-proof-finder
      { };
  python = pkgs.python3.withPackages (ps: [
    ps.mpmath
    ps.numpy
    ps.scipy
    ps.sympy
    ps.z3-solver
  ]);
  rea =
    config.services.hermes-agent.package.python.pkgs.callPackage ../../pkgs/hermes-agent-plugins-rea
      { };
  security =
    config.services.hermes-agent.package.python.pkgs.callPackage
      ../../pkgs/hermes-agent-plugins-security
      { };
in
{
  home.sessionVariables.DISABLE_ERROR_REPORTING = "1";
  services.hermes-agent = {
    enable = true;
    environment = {
      AGENT_BROWSER_ARGS = mkIf pkgs.stdenv.hostPlatform.isLinux "--use-angle=gl-egl";
      AGENT_BROWSER_EXECUTABLE_PATH = getExe pkgs.brave;
      KUBECONFIG = toString (
        json.generate "kubeconfig" {
          apiVersion = "v1";
          clusters = [
            {
              cluster.server = "https://nishir-k8s-operator.taila659a.ts.net";
              name = "nishir-k8s-operator.taila659a.ts.net";
            }
          ];
          contexts = [
            {
              context = {
                cluster = "nishir-k8s-operator.taila659a.ts.net";
                namespace = "shikanime";
                user = "tailscale-auth";
              };
              name = "nishir-k8s-operator.taila659a.ts.net";
            }
          ];
          current-context = "nishir-k8s-operator.taila659a.ts.net";
          kind = "Config";
          users = [
            {
              name = "tailscale-auth";
              user.token = "unused";
            }
          ];
        }
      );
    };
    environmentFiles = peers.mkHermesEnv {
      inherit (osConfig.sops) templates;
      owner = config.home.username;
    };
    extraDependencyGroups = [
      "anthropic"
      "computer-use"
      "piper"
      "voice"
    ];
    extraPackages =
      with pkgs;
      [
        agent-browser
        bitwarden-cli
        curl
        dart
        defuddle
        elan
        gleam
        gh
        gopls
        intelephense
        kubectl
        nixd
        nodejs
        poppler-utils
        powershell
        prisma_7
        pyright
        python
        shellcheck
        tectonic
        yarn
        zls
      ]
      ++ optionals stdenv.hostPlatform.isLinux [ bubblewrap ];
    extraPythonPackages = [
      advancedDelegation
      google
      honchoAi
      memoryWiki
      obsidian
      proofFinder
      rea
      security
    ];
    settings = {
      bot_desktop.auto_start = true;
      curator = {
        consolidate = true;
        prune_builtins = true;
      };
      dashboard.oauth.self_hosted = {
        client_id = "hermes-agent";
        issuer = "https://accounts.i.shikanime.studio";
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
      fallback_providers = [
        {
          model = "z-ai/glm-flash-latest";
          provider = "shikanime";
        }
        {
          model = "shikanime/flash-auto";
          provider = "shikanime";
        }
      ];
      kanban.orchestrator_profile = "orchestrator";
      lsp.servers.powershell.command = [
        "${pkgs.powershell-editor-services}/lib/powershell-editor-services"
      ];
      memory.provider = "honcho";
      moa = {
        default_preset = "default";
        presets = {
          broad = {
            aggregator = {
              model = "z-ai/glm-latest";
              provider = "shikanime";
            };
            enabled = true;
            reference_models = [
              {
                model = "deepseek/deepseek-flash-latest";
                provider = "shikanime";
              }
              {
                model = "z-ai/glm-flash-latest";
                provider = "shikanime";
              }
              {
                model = "openai/gpt-luna-latest";
                provider = "shikanime";
              }
              {
                model = "mistralai/mistral-flash-latest";
                provider = "shikanime";
              }
            ];
          };
          default = {
            aggregator = {
              model = "z-ai/glm-latest";
              provider = "shikanime";
            };
            enabled = true;
            fanout = "user_turn";
            reference_models = [
              {
                model = "z-ai/glm-flash-latest";
                provider = "shikanime";
              }
              {
                model = "deepseek/deepseek-flash-latest";
                provider = "shikanime";
              }
              {
                model = "openai/gpt-luna-latest";
                provider = "shikanime";
              }
              {
                model = "mistralai/mistral-flash-latest";
                provider = "shikanime";
              }
            ];
          };
        };
      };
      model = {
        base_url = "https://inference.i.shikanime.studio/v1";
        default = "z-ai/glm-latest";
        provider = "custom:shikanime";
      };
      platform_toolsets = {
        api_server = [
          "hermes-api-server"
          "a2a"
          "kanban"
        ];
        cli = [
          "hermes-cli"
          "a2a"
          "kanban"
        ];
      };
      platforms.a2a.enabled = true;
      plugins.enabled = [
        "advanced-delegation"
        "disk-cleanup"
        "google"
        "hermes-security"
        "honcho"
        "memory-wiki"
        "obsidian"
        "platforms/a2a-platform"
        "proof-finder"
        "rea"
        "security-guidance"
      ];
      privacy.redact_pii = true;
      providers = {
        shikanime = {
          api = "https://inference.i.shikanime.studio/v1";
          default_model = "shikanime/flash-auto";
          key_env = "INFERENCE_API_KEY";
          session_affinity_header = "x-session-id";
          transport = "chat_completions";
        };
      };
      sessions = {
        auto_archive = true;
        auto_prune = true;
      };
      stt.local.model = "medium";
      telemetry.shared_metrics = {
        enabled = false;
        send = false;
      };
      tts.provider = "piper";
      vault.key_storage = "file";
      webapp.enabled = true;
    };
  };
  programs = {
    claude-code.enable = true;
    codex = {
      enable = true;
      mutableSettings = true;
      settings.analytics.enabled = false;
    };
  };
}
