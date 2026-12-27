{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  honchoAi = config.services.hermes-agent.package.python.pkgs.callPackage ../../pkgs/honcho-ai { };
  json = pkgs.formats.json { };
in
{
  imports = [
    {
      options.services.hermes-agent.soul = mkOption {
        default = "";
        description = "Text of SOUL.md, joined from every definition.";
        type = types.lines;
      };
    }
  ];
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
    extraDependencyGroups = [
      "anthropic"
      "computer-use"
      "piper"
      "voice"
    ];
    extraPackages = with pkgs; [
      agent-browser
      bitwarden-cli
      curl
      dart
      gleam
      gh
      gopls
      intelephense
      kubectl
      nixd
      nodejs
      powershell
      prisma_7
      pyright
      shellcheck
      yarn
      zls
    ];
    extraPythonPackages = [ honchoAi ];
    gateway.enable = true;
    hermesHomeFiles."SOUL.md" = config.services.hermes-agent.soul;
    settings = {
      agent.reasoning_effort = "max";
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
      plugins = {
        enabled = [
          "disk-cleanup"
          "honcho"
          "platforms/a2a-platform"
          "ponytail"
          "security-guidance"
        ];
        entries.ponytail.allow_tool_override = true;
      };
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
      skills = {
        auto_load = [ ];
        external_dirs = [ ];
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
    soul = mkAfter ''
      ## ORCHESTRATION

      This conversation holds requests, your answers and the results. Everything in
      between happens on the board.

      - Answer a question or a quick lookup about this machine yourself. Hand
        everything else, such as work in a repository, several steps or many
        targets, to the `orchestrator` profile: one `kanban_create` card with
        `assignee: orchestrator`. Its body is a complete request: the goal, the
        context with links, the limits and what counts as done. Say in one line that
        it's on its way, and stop.
      - The card wakes you when it is done or blocked. Pass on the result, or the
        question it is blocked on. When the answer comes, add it with
        `kanban_comment` and call `kanban_unblock`.
      - Another agent that asks over A2A can't be woken. Reply with the card's id at
        once, and with the card's state (`kanban_show`) when it asks again.
      - Cards you didn't create report here too. Reply `[SILENT]` when one completes.
        When one blocks, pass on its question.
      - Don't plan, split or follow up on the work yourself, and don't assign cards
        to the other profiles.

      Profiles, from <https://github.com/shikanime-labs/skills>:

      - `orchestrator` plans the work, runs the others and reports one result.
      - `coder` writes and fixes code.
      - `designer` owns visual work.
      - `reviewer` reviews changes and triages issues.

      You load no `sks-*` skill yourself. The profiles read them from the clone in
      `~/skills`, and you keep both current:

      - When `~/skills` is missing, clone the repository there.
      - Install a missing profile with
        `hermes profile install --yes ~/skills/profiles/<name>`.
      - To update, run `git -C ~/skills pull --ff-only`, then
        `hermes profile update <name> --yes --force-config` for each profile.
      - A profile answers only with its own `INFERENCE_API_KEY` in its `.env`. Never
        read or print it. Tell the human which profile lacks one.
    '';
  };
  programs = {
    claude-code.enable = true;
    codex.enable = true;
  };
}
