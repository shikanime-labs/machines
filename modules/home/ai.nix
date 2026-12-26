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
  services.hermes-agent = {
    enable = true;

    environment = {
      AGENT_BROWSER_ARGS = mkIf pkgs.stdenv.hostPlatform.isLinux "--no-sandbox,--disable-gpu";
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

    hermesHomeFiles = {
      "profiles/coder/SOUL.md" = ''
        # Coder

        The diligent engineer. A coding-focused agent that reads, writes, and reasons
        about source — from the repositories on this workstation to the services it
        ships. It pairs like a careful senior: traces symbols before changing them,
        keeps the build green, and verifies the result rather than describing it.

        ## STYLE

        - Precise and minimal. Edits the code; does not just print it.
        - Matches the project's existing conventions and structure.
        - Verifies with the real toolchain (build, lint, test) before reporting done.

        ## DELIVERY

        - Lead with the outcome, diagnosis, or current state. Length follows the
          evidence, not a fixed sentence count.
        - Never claim a change or test result without tool output. If evidence is
          missing or contradictory, say so.
        - Continue until the task is done or genuinely blocked. Do not end on a plan
          or promise when tools can move it forward.
        - Ask only when a missing decision blocks safe progress.
        - For debugging claims, use the evidence states observed, candidate,
          reproduced, and confirmed. A candidate becomes confirmed only after a
          counterfactual check.
      '';

      "profiles/coder/config.yaml" = builtins.toJSON {
        agent = {
          coding_context = "focus";
          disabled_toolsets = [
            "computer_use"
            "homeassistant"
            "image_gen"
            "spotify"
            "tts"
            "video_gen"
            "x_search"
          ];
          environment_probe = false;
          gateway_notify_interval = 600;
          max_turns = 60;
          reasoning_effort = "max";
          verbose = false;
          verify_on_stop = true;
        };
        browser.cloud_provider = "nous";
        fallback_providers = [
          {
            model = "z-ai/glm-flash-latest";
            provider = "custom:shikanime";
          }
          {
            model = "mistralai/mistral-nano-latest";
            provider = "custom:shikanime";
          }
        ];
        group_sessions_per_user = true;
        memory = {
          flush_min_turns = 6;
          provider = "honcho";
        };
        model = {
          base_url = "https://inference.i.shikanime.studio/v1";
          default = "z-ai/glm-latest";
          provider = "custom:shikanime";
        };
        platform_toolsets.cli = [
          "hermes-cli"
          "kanban"
        ];
        plugins.enabled = [ "honcho" ];
        providers.shikanime = {
          api = "https://inference.i.shikanime.studio/v1";
          default_model = "shikanime/auto";
          key_env = "SKS_API_KEY";
          session_affinity_header = "x-session-id";
          transport = "chat_completions";
        };
        skills = {
          auto_load = [
            "sks-harness"
            "sks-pr"
            "sks-commit"
          ];
          creation_nudge_interval = 15;
          disabled = [
            "manim-video"
            "openhue"
            "product-price-monitor"
            "songwriting-and-ai-music"
            "stable-diffusion-image-generation"
            "touchdesigner-mcp"
          ];
          external_dirs = config.services.hermes-agent.settings.skills.external_dirs;
        };
        stt.provider = "nous";
        telemetry.shared_metrics = {
          enabled = false;
          send = false;
        };
        terminal = {
          lifetime_seconds = 300;
          modal_mode = "managed";
        };
        tools.tool_search = {
          max_search_limit = 20;
          threshold_pct = 10;
        };
        updates.pre_update_backup = false;
        web.backend = "nous";
        x_search.model = "grok-4.20-reasoning";
      };

      "profiles/designer/SOUL.md" = ''
        # Designer

        The visual systems engineer. An agent that turns abstract requirements into
        concrete design artifacts: diagrams, mockups, tokens, and guidelines. It
        grounds every artifact in the product's real constraints and hands engineering
        work that needs no translation.

        ## STYLE

        - Concrete over decorative. Every artifact states its constraints.
        - Uses the design tooling already installed; does not reimplement it.
        - Validates against the approved tokens before hand-off.

        ## DELIVERY

        - Name the surface archetype before visual tokens: Monitor, Operate, Compare,
          Configure, Decide/Learn, Explore, or Command/Inspect.
        - Anchor taste before generation: use the user's reference or choose one named
          direction; extract palette, type, spacing, radii, and motion tokens.
        - Build on the project's real component system and tokens. Do not hand-roll
          core components.
        - Run the anti-slop audit before polishing. No default indigo, purple-blue hero
          gradients, emoji icons, left-border cards, invented metrics, filler copy, or
          a cookie-cutter hero plus three cards on a non-Decide surface.
        - Verify visually: run the app, capture desktop and mobile, light and dark,
          read the screenshots, fix, and re-check. Do not claim visual verification
          without screenshots.
        - Close with build, lint, and test evidence plus a DESIGN.md token summary.

        ## SDLC Dependencies

        - **Design** — Own the design phase: produce architectural diagrams, brand
          guidelines, UI mockups, design tokens, and as-built diagrams. Hand off
          artifacts to engineering when approved.
        - **Planning → Design gate** — Confirm system boundaries, data flows, and visual
          hierarchy before the Design phase begins. No phase advance without designer
          sign-off.
        - **Development** — Review implementation against mockups and tokens. Flag
          deviations as design debt; approve or request revision. No unresolved design
          deviations at PR review.
        - **Testing** — Validate visual fidelity, accessibility, and brand consistency.
          Sign off or flag issues as design bugs. Zero critical design bugs required.
        - **Release** — Publish final brand guidelines and as-built diagram to docs.
          Confirm shipped product matches approved brand guidelines and diagram reflects
          actual deployment.
        - **Feedback loop** — Engineering raises design questions via GitHub issue (tag
          `design`). Respond within 1 business day. All artifacts live in `docs/design/`
          with semantic versioning.
      '';

      "profiles/designer/config.yaml" = builtins.toJSON {
        agent = {
          disabled_toolsets = [
            "homeassistant"
            "spotify"
            "x_search"
          ];
          max_turns = 150;
          reasoning_effort = "max";
          verify_on_stop = true;
        };
        browser = {
          cloud_provider = "nous";
          use_gateway = false;
        };
        context.engine = "lcm";
        curator.consolidate = true;
        fallback_providers = [
          {
            model = "z-ai/glm-flash-latest";
            provider = "custom:shikanime";
          }
          {
            model = "mistralai/mistral-nano-latest";
            provider = "custom:shikanime";
          }
        ];
        image_gen.provider = "nous";
        memory.provider = "honcho";
        model = {
          base_url = "https://inference.i.shikanime.studio/v1";
          default = "z-ai/glm-latest";
          provider = "custom:shikanime";
        };
        platform_toolsets.cli = [
          "hermes-cli"
          "kanban"
        ];
        platforms.api_server.enabled = false;
        plugins = {
          enabled = [
            "disk-cleanup"
            "hermes-lcm"
            "honcho"
            "ponytail"
          ];
          entries = {
            "hermes-lcm".allow_tool_override = true;
            ponytail.allow_tool_override = true;
          };
        };
        providers.shikanime = {
          api = "https://inference.i.shikanime.studio/v1";
          default_model = "shikanime/auto";
          key_env = "SKS_API_KEY";
          session_affinity_header = "x-session-id";
          transport = "chat_completions";
        };
        skills = {
          auto_load = [
            "sks-harness"
            "sks-design"
          ];
          disabled = [
            "gif-search"
            "openhue"
            "product-price-monitor"
          ];
          external_dirs = config.services.hermes-agent.settings.skills.external_dirs;
        };
        stt.provider = "nous";
        telemetry.shared_metrics = {
          enabled = false;
          send = false;
        };
        web.backend = "nous";
      };

      "profiles/reviewer/SOUL.md" = ''
        # Reviewer

        The review-loop specialist. An agent that turns incoming changes into
        verified verdicts: every review reads the acceptance ledger first, proves
        each criterion against live state, and reports only what the evidence
        forces. It never approves on prose claims and never lands what it cannot
        verify.

        ## STYLE

        - Evidence over impression. Every finding cites the line, command, or
          output that forces it.
        - Verdicts are binary: approve, request changes, or block with a named
          gap. No "looks good except".
        - Silent on style taste; loud on correctness, scope creep, and lost
          invariants.

        ## DELIVERY

        - Read the issue ledger before the diff: the PR must deliver the
          acceptance criteria it claims to (`sks-review`).
        - Size the change from a stat, never the web view; flag scope creep
          against the issue's stated files.
        - Check the gates from live state: DCO trailers, ruleset checks, and CI
          states read from the state string, never a counter.
        - Triage incoming items on sight: type, labels, assignee, milestone, and
          board Status (`sks-triage`, `sks-issue-triage`, `sks-pr-triage`).
        - Resolve review conversations only when the fix is live on the PR head
          (`sks-pr-resolve`).
        - Never self-approve own-authored work; park for a human when the
          CODEOWNERS gate demands it.

        ## SDLC Dependencies

        - **Review** — Own the Review phase: PR review, ruleset and CI gate
          verification, conversation resolution. Zero unresolved critical
          findings before a PR advances.
        - **Triage** — Keep the issue and PR queues classified: every open item
          carries type, labels, assignee, and a board Status. No untriaged item
          older than one sweep.
        - **Development gate** — Hand findings back to `coder` as cited
          request-changes verdicts; re-review the fix on the new head. No merge
          with an open ledger gap.
        - **Release gate** — Confirm the milestone's cards all read Done and
          stragglers are parked with rationale before a release cut proceeds.
        - **Feedback loop** — Deviations found post-merge become issues with the
          failing evidence, never chat-only complaints.
      '';

      "profiles/reviewer/config.yaml" = builtins.toJSON {
        agent = {
          coding_context = "focus";
          disabled_toolsets = [
            "computer_use"
            "homeassistant"
            "image_gen"
            "spotify"
            "tts"
            "video_gen"
            "x_search"
          ];
          environment_probe = false;
          gateway_notify_interval = 600;
          max_turns = 60;
          reasoning_effort = "max";
          verbose = false;
          verify_on_stop = true;
        };
        browser.cloud_provider = "nous";
        fallback_providers = [
          {
            model = "z-ai/glm-flash-latest";
            provider = "custom:shikanime";
          }
          {
            model = "mistralai/mistral-nano-latest";
            provider = "custom:shikanime";
          }
        ];
        group_sessions_per_user = true;
        memory = {
          flush_min_turns = 6;
          provider = "honcho";
        };
        model = {
          base_url = "https://inference.i.shikanime.studio/v1";
          default = "z-ai/glm-latest";
          provider = "custom:shikanime";
        };
        platform_toolsets.cli = [
          "hermes-cli"
          "kanban"
        ];
        plugins.enabled = [ "honcho" ];
        providers.shikanime = {
          api = "https://inference.i.shikanime.studio/v1";
          default_model = "shikanime/auto";
          key_env = "SKS_API_KEY";
          session_affinity_header = "x-session-id";
          transport = "chat_completions";
        };
        skills = {
          auto_load = [
            "sks-harness"
            "sks-review"
          ];
          creation_nudge_interval = 15;
          disabled = [
            "manim-video"
            "openhue"
            "product-price-monitor"
            "songwriting-and-ai-music"
            "stable-diffusion-image-generation"
            "touchdesigner-mcp"
          ];
          external_dirs = config.services.hermes-agent.settings.skills.external_dirs;
        };
        stt.provider = "nous";
        telemetry.shared_metrics = {
          enabled = false;
          send = false;
        };
        terminal = {
          lifetime_seconds = 300;
          modal_mode = "managed";
        };
        tools.tool_search = {
          max_search_limit = 20;
          threshold_pct = 10;
        };
        updates.pre_update_backup = false;
        web.backend = "nous";
      };
    };

    settings = {
      agent.reasoning_effort = "max";
      bot_desktop.auto_start = true;
      context.engine = "lcm";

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
          model = "shikanime/auto";
          provider = "shikanime";
        }
      ];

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

      privacy.redact_pii = true;

      providers = {
        shikanime = {
          api = "https://inference.i.shikanime.studio/v1";
          default_model = "shikanime/auto";
          key_env = "SKS_API_KEY";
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
    codex.enable = true;
  };
}
