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
      ../../pkgs/hermes-agent-plugin-advanced-delegation
      { };
  agentBrowser = pkgs.callPackage ../../pkgs/agent-browser { };
  claudeSubscription =
    config.services.hermes-agent.package.python.pkgs.callPackage
      ../../pkgs/hermes-agent-plugin-claude-subscription
      { };
  google =
    config.services.hermes-agent.package.python.pkgs.callPackage ../../pkgs/hermes-agent-plugin-google
      { };
  honchoAi = config.services.hermes-agent.package.python.pkgs.callPackage ../../pkgs/honcho-ai { };
  json = pkgs.formats.json { };
  obsidian =
    config.services.hermes-agent.package.python.pkgs.callPackage ../../pkgs/hermes-agent-plugin-obsidian
      { };
  peers = pkgs.callPackage ../lib/peers.nix { };
  proofFinder =
    config.services.hermes-agent.package.python.pkgs.callPackage
      ../../pkgs/hermes-agent-plugin-proof-finder
      { };
  rea =
    config.services.hermes-agent.package.python.pkgs.callPackage ../../pkgs/hermes-agent-plugin-rea
      { inherit (pkgs) nodejs; };
  security =
    config.services.hermes-agent.package.python.pkgs.callPackage ../../pkgs/hermes-agent-plugin-security
      { };
in
{
  home.sessionVariables.DISABLE_ERROR_REPORTING = "1";
  programs = {
    claude-code.enable = true;
    codex = {
      enable = true;
      mutableSettings = true;
      settings.analytics.enabled = false;
    };
  };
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
        agentBrowser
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
        shellcheck
        tectonic
        yarn
        zls
      ]
      ++ optionals stdenv.hostPlatform.isLinux [ bubblewrap ];
    extraPythonPackages = [
      advancedDelegation
      claudeSubscription
      google
      honchoAi
      obsidian
      proofFinder
      rea
      security
    ];
    settings = {
      agent.reasoning_effort = "high";
      bot_desktop.auto_start = true;
      compression.threshold_tokens = 100000;
      curator = {
        consolidate = true;
        prune_builtins = true;
      };
      dashboard.oauth.self_hosted = {
        client_id = "hermes-agent";
        issuer = "https://accounts.i.shikanime.studio";
      };
      delegation = {
        compression_threshold_tokens = 60000;
        max_concurrent_children = 2;
        max_iterations = 30;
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
          model = "shikanime/mesh-auto";
          provider = "shikanime";
        }
        {
          model = "shikanime/free-auto";
          provider = "shikanime";
        }
      ];
      kanban = {
        auto_decompose = false;
        auto_promote_children = false;
        max_in_progress = 3;
        max_in_progress_per_profile = 2;
        orchestrator_profile = "orchestrator";
      };
      local_runtime.enabled = true;
      lsp.servers.powershell.command = [
        "${pkgs.powershell-editor-services}/lib/powershell-editor-services"
      ];
      memory.provider = "honcho";
      moa = {
        default_preset = "default";
        presets = {
          broad = {
            aggregator = {
              model = "shikanime/pro-auto";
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
              model = "shikanime/pro-auto";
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
        default = "shikanime/flash-auto";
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
        "claude-subscription-directsdk-experimental"
        "disk-cleanup"
        "google"
        "hermes-security"
        "honcho"
        "obsidian"
        "platforms/a2a-platform"
        "proof-finder"
        "rea"
        "security-guidance"
      ];
      privacy.redact_pii = true;
      providers.shikanime = {
        api = "https://inference.i.shikanime.studio/v1";
        default_model = "shikanime/flash-auto";
        key_env = "INFERENCE_API_KEY";
        # No model catalog lists the routers. Without this, Hermes sends them a
        # description of an image instead of the image.
        models = {
          "shikanime/flash-auto".supports_vision = true;
          "shikanime/pro-auto".supports_vision = true;
        };
        session_affinity_header = "x-session-id";
        transport = "chat_completions";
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
      terminal.cwd = config.home.homeDirectory;
      tts.provider = "piper";
      vault.key_storage = "file";
      webapp.enabled = true;
    };
  };
}
