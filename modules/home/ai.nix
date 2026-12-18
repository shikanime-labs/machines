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

  mkA2aAgent =
    {
      name,
      capabilities,
      url ? "https://${name}.taila659a.ts.net:9900",
    }:
    {
      inherit capabilities url;
      auth = {
        type = "bearer";
        token = "\${env:A2A_OWN_TOKEN}";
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
      map (
        peer: lib.nameValuePair peer.name { url = "https://${peer.name}.taila659a.ts.net:8642"; }
      ) peers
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

  # Per-host A2A peer sets computed from the same fleet data the OS-level
  # users/*.nix modules use, so the gateway's env credentials match the
  # configured a2a_agents/bot_peers on every host (cluster peers included).
  fleetData = pkgs.callPackage ../nixos/lib/fleet.nix { };
  peersLib = pkgs.callPackage ../nixos/lib/peers.nix { };
  otherPeers = peersLib.mkOtherPeers {
    inherit (fleetData) peers;
    hostName = osConfig.networking.hostName;
  };
  a2aTargets = peersLib.mkA2aTargets {
    inherit (fleetData) clusterPeers workstationPeers hubPeers;
    hostName = osConfig.networking.hostName;
  };
  hubTrust = peersLib.mkHubTrust {
    inherit (fleetData) hubPeers workstationPeers;
    hostName = osConfig.networking.hostName;
  };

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
      "matrix"
      "messaging"
      "piper"
      "voice"
    ];

    hermesHomeFiles = {
      "honcho.json" = builtins.toJSON {
        baseUrl = "https://honcho.i.shikanime.studio";
        hosts.hermes = {
          aiPeer = "hermes";
          dialecticCadence = 3;
          dialecticReasoningLevel = "low";
          enabled = true;
          observationMode = "directional";
          peerName = osConfig.networking.hostName;
          pinPeerName = false;
          recallMode = "hybrid";
          saveMessages = true;
          sessionStrategy = "per-session";
          workspace = "hermes";
          writeFrequency = "async";
        };
      };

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
            model = "z-ai/glm-5.3-flash";
            provider = "custom:shikanime";
          }
          {
            model = "qwen/qwen4-35b-a3b";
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
          default = "z-ai/glm-5.4";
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
          session_affinity_header = "x-sks-session-id";
          transport = "chat_completions";
        };
        skills = {
          auto_load = [
            "sks-context"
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
            model = "z-ai/glm-5.3-flash";
            provider = "custom:shikanime";
          }
          {
            model = "qwen/qwen4-35b-a3b";
            provider = "custom:shikanime";
          }
        ];
        image_gen.provider = "nous";
        memory.provider = "honcho";
        model = {
          base_url = "https://inference.i.shikanime.studio/v1";
          default = "z-ai/glm-5.4";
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
          session_affinity_header = "x-sks-session-id";
          transport = "chat_completions";
        };
        skills = {
          auto_load = [
            "sks-context"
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
            model = "z-ai/glm-5.3-flash";
            provider = "custom:shikanime";
          }
          {
            model = "qwen/qwen4-35b-a3b";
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
          default = "z-ai/glm-5.4";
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
          session_affinity_header = "x-sks-session-id";
          transport = "chat_completions";
        };
        skills = {
          auto_load = [
            "sks-context"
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
      skills.auto_load = [ "sks-context" ];
      curator = {
        consolidate = true;
        prune_builtins = true;
      };

      secrets.command = lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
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

      matrix = {
        allowed_rooms = [ "#automata:matrix.taila659a.ts.net" ];
        allowed_users = [
          "@admin:matrix.taila659a.ts.net"
          "@shikanime:matrix.taila659a.ts.net"
        ];
      };

      privacy.redact_pii = true;

      providers = {
        shikanime = {
          api = "https://inference.i.shikanime.studio/v1";
          transport = "chat_completions";
          key_env = "SKS_API_KEY";
          session_affinity_header = "x-sks-session-id";
          default_model = "shikanime/auto";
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

      stt.local.model = "medium";
      tts.provider = "piper";
      vault.key_storage = "file";

      webapp.enabled = true;

      lsp.servers.powershell.command = [ "${powershellEditorServices}/lib/powershell-editor-services" ];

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
    };
  };

  # The gateway runs as a systemd user unit, which OS-level sops restartUnits
  # cannot reach. Order it after the sops-nix user unit and re-merge .env at
  # unit start (waiting for the rendered secret files, which on a fresh boot
  # only appear once the user manager runs sops-nix), so the first start
  # already carries the credentials. Afterwards, restart the unit whenever
  # activation rewrote .env with new values (secret rotation).
  systemd.user.services.hermes-agent =
    lib.mkIf (pkgs.stdenv.hostPlatform.isLinux && config.services.hermes-agent.gateway.enable)
      {
        unitConfig = {
          After = [ "sops-nix.service" ];
          Wants = [ "sops-nix.service" ];
        };
        serviceConfig.ExecStartPre =
          let
            cfg = config.services.hermes-agent;
            envBase = pkgs.writeText "hermes-env-base" (
              lib.concatStringsSep "\n" (lib.mapAttrsToList (k: v: "${k}=${v}") cfg.environment) + "\n"
            );
          in
          pkgs.writeShellScript "hermes-env-refresh" ''
            set -eu
            dest="${cfg.hermesHome}/.env"
            for f in ${lib.concatStringsSep " " cfg.environmentFiles}; do
              i=0
              until [ -r "$f" ] || [ "$i" -ge 60 ]; do sleep 1; i=$((i + 1)); done
            done
            tmp="$(mktemp)"
            install -m 0600 ${envBase} "$tmp"
            for f in ${lib.concatStringsSep " " cfg.environmentFiles}; do
              if [ -r "$f" ]; then
                printf '\n' >> "$tmp"
                cat "$f" >> "$tmp"
              fi
            done
            install -m 0600 "$tmp" "$dest"
            rm -f "$tmp"
          '';
      };

  home.activation.hermesAgentEnvRestart =
    lib.mkIf (pkgs.stdenv.hostPlatform.isLinux && config.services.hermes-agent.gateway.enable)
      (
        lib.hm.dag.entryAfter [ "hermesAgentSetup" ] ''
          envFile="${config.services.hermes-agent.hermesHome}/.env"
          stamp="$envFile.stamp"
          if [ -r "$envFile" ]; then
            sum="$(sha256sum "$envFile" | cut -d' ' -f1)"
            old="$(cat "$stamp" 2>/dev/null || true)"
            if [ "$sum" != "$old" ]; then
              printf '%s\n' "$sum" > "$stamp"
              ${pkgs.systemd}/bin/systemctl --user try-restart hermes-agent.service 2>/dev/null || true
            fi
          fi
        ''
      );

  sops = {
    age.keyFile =
      let
        user = config.home.username;
        secrets = osConfig.sops.secrets;
      in
      if (secrets ? "${user}-age-key") then
        secrets."${user}-age-key".path
      else if (secrets ? shikanime-age-keys) then
        secrets.shikanime-age-keys.path
      else
        osConfig.sops.age.keyFile;

    secrets = {
      hermes-agent-desktop-token.sopsFile = ../../secrets/machine.enc.yaml;
      hermes-agent-sks-api-key.sopsFile = ../../secrets/machine.enc.yaml;
      hermes-agent-github-token.sopsFile = ../../secrets/machine.enc.yaml;
    }
    // (mkA2aTokenSecrets fleetData.peers)
    // (mkPeerApiServerKeySecrets fleetData.peers);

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
        A2A_PEER_TOKENS=${mkA2aPeerTokens otherPeers}
        A2A_TRUSTED_PEERS=${mkA2aTrustedPeers (a2aTargets ++ hubTrust)}
      '';
      hermes-agent-peer-keys-env.content = toString (mkPeerKeyEnvs otherPeers);
    };
  };
}
