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

  telshaHermesRootConfig = {
    _config_version = 57;
    a2a_agents = {
      automata = {
        auth = {
          token = "\${env:A2A_OWN_TOKEN}";
          type = "bearer";
        };
        capabilities = [
          "command"
          "workstation"
        ];
        url = "https://a2a.automata.i.shikanime.studio";
      };
      ishtar = {
        auth = {
          token = "\${env:A2A_OWN_TOKEN}";
          type = "bearer";
        };
        capabilities = [
          "command"
          "workstation"
        ];
        url = "http://ishtar.taila659a.ts.net:9900";
      };
      nixtar = {
        auth = {
          token = "\${env:A2A_OWN_TOKEN}";
          type = "bearer";
        };
        capabilities = [
          "graphical"
          "media"
          "nvidia"
          "k8s-leader"
        ];
        url = "https://nixtar.taila659a.ts.net:9900";
      };
    };
    agent = {
      api_max_retries = 3;
      clarify_timeout = 600;
      disabled_toolsets = [ ];
      environment_hint = "";
      environment_probe = true;
      gateway_auto_continue_freshness = 3600;
      gateway_notify_interval = 180;
      gateway_timeout = 1800;
      gateway_timeout_warning = 900;
      image_input_mode = "auto";
      max_turns = 90;
      restart_drain_timeout = 180;
      service_tier = "";
      task_completion_guidance = true;
      tool_use_enforcement = "auto";
    };
    approvals = {
      cron_mode = "deny";
      destructive_slash_confirm = true;
      mcp_reload_confirm = true;
      mode = "off";
      timeout = 60;
    };
    auxiliary = {
      approval = {
        api_key = "";
        base_url = "";
        extra_body = { };
        model = "";
        provider = "auto";
        timeout = 30;
      };
      compression = {
        api_key = "";
        base_url = "";
        extra_body = { };
        model = "";
        provider = "auto";
        timeout = 120;
      };
      curator = {
        api_key = "";
        base_url = "";
        extra_body = { };
        model = "";
        provider = "auto";
        timeout = 600;
      };
      kanban_decomposer = {
        api_key = "";
        base_url = "";
        extra_body = { };
        model = "";
        provider = "auto";
        timeout = 180;
      };
      mcp = {
        api_key = "";
        base_url = "";
        extra_body = { };
        model = "";
        provider = "auto";
        timeout = 30;
      };
      profile_describer = {
        api_key = "";
        base_url = "";
        extra_body = { };
        model = "";
        provider = "auto";
        timeout = 60;
      };
      skills_hub = {
        api_key = "";
        base_url = "";
        extra_body = { };
        model = "";
        provider = "auto";
        timeout = 30;
      };
      title_generation = {
        api_key = "";
        base_url = "";
        extra_body = { };
        model = "";
        provider = "auto";
        timeout = 30;
      };
      triage_specifier = {
        api_key = "";
        base_url = "";
        extra_body = { };
        model = "";
        provider = "auto";
        timeout = 120;
      };
      vision = {
        api_key = "";
        base_url = "";
        download_timeout = 30;
        extra_body = { };
        model = "";
        provider = "auto";
        timeout = 120;
      };
      web_extract = {
        api_key = "";
        base_url = "";
        extra_body = { };
        model = "";
        provider = "auto";
        timeout = 360;
      };
    };
    bedrock = {
      discovery = {
        enabled = true;
        provider_filter = [ ];
        refresh_interval = 3600;
      };
      guardrail = {
        guardrail_identifier = "";
        guardrail_version = "";
        stream_processing_mode = "async";
        trace = "disabled";
      };
      region = "";
    };
    bot_peers = {
      automata = {
        url = "http://automata.taila659a.ts.net:8642";
      };
    };
    browser = {
      allow_private_urls = false;
      auto_local_for_private_urls = true;
      camofox = {
        adopt_existing_tab = false;
        loopback_host_alias = "host.docker.internal";
        managed_persistence = false;
        rewrite_loopback_urls = false;
        session_key = "";
        user_id = "";
      };
      cdp_url = "";
      cloud_provider = "browser-use";
      command_timeout = 30;
      dialog_policy = "must_respond";
      dialog_timeout_s = 300;
      engine = "auto";
      inactivity_timeout = 120;
      record_sessions = false;
      use_gateway = true;
    };
    checkpoints = {
      auto_prune = true;
      delete_orphans = true;
      enabled = false;
      max_file_size_mb = 10;
      max_snapshots = 20;
      max_total_size_mb = 500;
      min_interval_hours = 24;
      retention_days = 7;
    };
    code_execution = null;
    command_allowlist = [ ];
    compression = {
      abort_on_summary_failure = false;
      codex_gpt55_autoraise = true;
      enabled = true;
      hygiene_hard_message_limit = 400;
      protect_first_n = 3;
      protect_last_n = 20;
      target_ratio = 0.2;
      threshold = 0.5;
    };
    context = {
      engine = "lcm";
    };
    credential_pool_strategies = { };
    cron = {
      max_parallel_jobs = null;
      wrap_response = true;
    };
    curator = {
      archive_after_days = 90;
      backup = {
        enabled = true;
        keep = 5;
      };
      consolidate = true;
      interval_hours = 168;
      min_idle_hours = 2;
      prune_builtins = true;
      stale_after_days = 30;
    };
    dashboard = {
      basic_auth = {
        password = "";
        password_hash = "";
        secret = "";
        session_ttl_seconds = 0;
        username = "";
      };
      oauth = {
        client_id = "";
        portal_url = "";
        self_hosted = {
          client_id = "hermes-agent";
          issuer = "https://accounts.i.shikanime.studio";
        };
      };
      public_url = "";
      show_token_analytics = false;
      theme = "default";
    };
    delegation = {
      api_key = "";
      api_mode = "";
      base_url = "";
      child_timeout_seconds = 600;
      inherit_mcp_toolsets = true;
      max_concurrent_children = 3;
      max_iterations = 50;
      max_spawn_depth = 1;
      model = "";
      orchestrator_enabled = true;
      reasoning_effort = "";
      subagent_auto_approve = false;
    };
    discord = {
      allow_any_attachment = false;
      approval_mentions = true;
      auto_thread = true;
      dm_role_auth_guild = "";
      history_backfill = true;
      history_backfill_limit = 50;
      max_attachment_bytes = 33554432;
      missed_message_backfill = {
        enabled = true;
      };
      reactions = true;
      server_actions = "";
      thread_require_mention = false;
      voice_fx = {
        ack_enabled = true;
        ack_phrases = [
          "Let me look into that."
          "One moment."
          "Checking on that now."
          "Give me a sec."
          "On it."
        ];
        ambient_enabled = true;
        ambient_gain = 0.18;
        ambient_path = "";
        duck_gain = 0.06;
        enabled = false;
        speech_gain = 1.0;
      };
    };
    display = {
      bell_on_complete = true;
      bell_on_prompt = true;
      busy_input_mode = "steer";
      compact = false;
      copy_shortcut = "auto";
      ephemeral_system_ttl = 0;
      file_mutation_verifier = true;
      final_response_markdown = "strip";
      in_app_tips = false;
      in_app_tours = false;
      inline_diffs = true;
      interface = "tui";
      interim_assistant_messages = true;
      language = "en";
      persistent_output = true;
      persistent_output_max_lines = 200;
      personality = "kawaii";
      platforms = {
        discord = {
          streaming = false;
        };
        telegram = {
          streaming = true;
        };
      };
      resume_display = "full";
      resume_exchanges = 10;
      resume_max_assistant_chars = 200;
      resume_max_assistant_lines = 3;
      resume_max_user_chars = 300;
      resume_skip_tool_only = true;
      runtime_footer = {
        enabled = false;
        fields = [
          "model"
          "context_pct"
          "cwd"
        ];
      };
      show_cost = true;
      show_reasoning = true;
      skin = "mono";
      streaming = true;
      timestamps = false;
      tool_preview_length = 0;
      tool_progress = "all";
      tool_progress_command = false;
      tui_agents_nudge = true;
      tui_auto_resume_recent = false;
      tui_status_indicator = "kaomoji";
      turn_completion_explainer = true;
      user_message_preview = {
        first_lines = 2;
        last_lines = 2;
      };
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
    file_read_max_chars = 100000;
    gateway = {
      media_delivery_allow_dirs = [ ];
      multiplex_profiles = true;
      strict = false;
      trust_recent_files = true;
      trust_recent_files_seconds = 600;
    };
    goals = {
      max_turns = 20;
    };
    honcho = { };
    hooks = { };
    hooks_auto_accept = false;
    human_delay = {
      max_ms = 2500;
      min_ms = 800;
      mode = "off";
    };
    image_gen = null;
    kanban = {
      auto_decompose = true;
      auto_decompose_per_tick = 3;
      default_assignee = "";
      dispatch_in_gateway = true;
      dispatch_interval_seconds = 60;
      dispatch_stale_timeout_seconds = 14400;
      failure_limit = 2;
      max_in_progress_per_profile = null;
      orchestrator_profile = "";
      worker_log_backup_count = 1;
      worker_log_rotate_bytes = 2097152;
    };
    known_plugin_toolsets = {
      cli = [ "spotify" ];
      gateway = [ "spotify" ];
    };
    logging = {
      backup_count = 3;
      level = "INFO";
      max_size_mb = 5;
      memory_monitor = {
        enabled = true;
        interval_seconds = 300;
      };
    };
    lsp = {
      install_strategy = "auto";
      servers = {
        powershell = {
          command = [
            "/nix/store/sb19r1bsk91s8014lqz2g924f4cz5c5k-powershell-editor-services-4.7.0/lib/powershell-editor-services"
          ];
        };
      };
      wait_mode = "document";
      wait_timeout = 5.0;
    };
    matrix = {
      allowed_rooms = [ "#automata:matrix.taila659a.ts.net" ];
      allowed_users = [
        "@admin:matrix.taila659a.ts.net"
        "@shikanime:matrix.taila659a.ts.net"
      ];
      free_response_rooms = "";
    };
    mattermost = null;
    memory = {
      memory_char_limit = 2200;
      memory_enabled = true;
      provider = "honcho";
      user_char_limit = 1375;
      user_profile_enabled = true;
    };
    moa = {
      default_preset = "default";
      presets = {
        broad = {
          aggregator = {
            model = "z-ai/glm-5.4";
            provider = "shikanime";
          };
          enabled = true;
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
        };
        default = {
          aggregator = {
            model = "z-ai/glm-5.4";
            provider = "shikanime";
          };
          enabled = true;
          fanout = "user_turn";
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
        };
      };
    };
    model = {
      base_url = "https://inference.i.shikanime.studio/v1";
      default = "z-ai/glm-5.4";
      provider = "custom:shikanime";
    };
    model_catalog = {
      providers = { };
      ttl_hours = 1;
      url = "https://hermes-agent.nousresearch.com/docs/api/model-catalog.json";
    };
    network = {
      force_ipv4 = false;
    };
    onboarding = {
      seen = {
        busy_input_prompt = true;
        tool_progress_prompt = true;
      };
    };
    paste_collapse_char_threshold = 2000;
    paste_collapse_threshold = 5;
    paste_collapse_threshold_fallback = 5;
    personalities = { };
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
      discord = [
        "browser"
        "clarify"
        "code_execution"
        "computer_use"
        "cronjob"
        "delegation"
        "file"
        "image_gen"
        "memory"
        "messaging"
        "moa"
        "session_search"
        "skills"
        "terminal"
        "todo"
        "tts"
        "vision"
        "web"
      ];
    };
    platforms = {
      a2a = {
        enabled = true;
      };
    };
    plugins = {
      disabled = [
        "hermes-lcm"
        "session-ref"
      ];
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
        hermes-lcm = {
          allow_tool_override = true;
        };
        ponytail = {
          allow_tool_override = true;
        };
      };
      plugins = [
        "disk-cleanup"
        "hermes-lcm"
        "honcho"
        "memory-wiki"
        "ponytail"
        "security-guidance"
      ];
    };
    prefill_messages_file = "";
    privacy = {
      redact_pii = true;
    };
    prompt_caching = {
      cache_ttl = "5m";
    };
    providers = {
      shikanime = {
        api = "https://inference.i.shikanime.studio/v1";
        default_model = "shikanime/auto";
        key_env = "SHIKANIME_API_KEY";
        session_affinity_header = "x-sks-session-id";
        stale_timeout_seconds = 600;
        transport = "chat_completions";
      };
      shikanime-anthropic = {
        api = "https://inference.i.shikanime.studio/anthropic";
        default_model = "z-ai/glm-5.3";
        key_env = "SHIKANIME_API_KEY";
        models = [
          "z-ai/glm-5.3"
          "z-ai/glm-5.3-flash"
          "qwen/qwen3.8-flash"
        ];
        session_affinity_header = "x-sks-session-id";
        transport = "anthropic_messages";
      };
      shikanime-openai = {
        api = "https://inference.i.shikanime.studio/v1";
        default_model = "qwen/qwen3.8-flash";
        key_env = "SHIKANIME_API_KEY";
        models = [ "qwen/qwen3.8-flash" ];
        session_affinity_header = "x-sks-session-id";
        transport = "chat_completions";
      };
    };
    quick_commands = { };
    secrets = {
      bitwarden = {
        access_token_env = "BWS_ACCESS_TOKEN";
        auto_install = true;
        cache_ttl_seconds = 300;
        enabled = false;
        override_existing = true;
        project_id = "";
        server_url = "";
      };
      command = {
        command = "security find-generic-password -a hermes-agent -s hermes-secrets -w | base64 -d";
        enabled = true;
      };
    };
    security = {
      acked_advisories = [ ];
      allow_lazy_installs = true;
      allow_private_urls = false;
      redact_secrets = true;
      tirith_enabled = true;
      tirith_fail_open = true;
      tirith_path = "tirith";
      tirith_timeout = 5;
      website_blocklist = {
        domains = [ ];
        enabled = false;
        shared_files = [ ];
      };
    };
    session_reset = { };
    sessions = {
      auto_archive = true;
      auto_prune = true;
      min_interval_hours = 24;
      retention_days = 90;
      vacuum_after_prune = true;
      write_json_snapshots = false;
    };
    skills = {
      external_dirs = [ "/nix/store/195dmrk9c3qwzm10cjd7aqjr35bz1b7p-skills" ];
      guard_agent_created = false;
      inline_shell = false;
      inline_shell_timeout = 10;
      template_vars = true;
    };
    slack = {
      allowed_channels = "";
      channel_prompts = { };
      free_response_channels = "";
      require_mention = true;
    };
    streaming = {
      buffer_threshold = 24;
      cursor = " ▉";
      edit_interval = 0.8;
      fresh_final_after_seconds = 60.0;
      transport = "auto";
    };
    stt = {
      enabled = true;
      local = {
        language = "";
        model = "base";
      };
      provider = {
        diarize = false;
        language_code = "";
        model = "voxtral-mini-latest";
        model_id = "scribe_v2";
        tag_audio_events = false;
      };
      remote = {
        model = "whisper-1";
      };
    };
    telegram = {
      allowed_chats = "";
    };
    telemetry = {
      shared_metrics = {
        enabled = false;
        offer_version = 2;
        send = false;
      };
    };
    terminal = {
      auto_source_bashrc = true;
      backend = "local";
      container_cpu = 1;
      container_disk = 51200;
      container_memory = 5120;
      container_persistent = true;
      cwd = "/Users/shikanimedeva";
      daytona_image = "nikolaik/python-nodejs:python3.11-nodejs20";
      docker_env = { };
      docker_extra_args = [ ];
      docker_forward_env = [ ];
      docker_image = "nikolaik/python-nodejs:python3.11-nodejs20";
      docker_mount_cwd_to_workspace = false;
      docker_run_as_host_user = false;
      docker_volumes = [ ];
      env_passthrough = [ ];
      modal_image = "nikolaik/python-nodejs:python3.11-nodejs20";
      modal_mode = "auto";
      persistent_shell = true;
      shell_init_files = [ ];
      singularity_image = "docker://nikolaik/python-nodejs:python3.11-nodejs20";
      timeout = 180;
      vercel_runtime = "node24";
    };
    timezone = "";
    tool_loop_guardrails = {
      hard_stop_after = {
        exact_failure = 5;
        idempotent_no_progress = 5;
        same_tool_failure = 8;
      };
      hard_stop_enabled = false;
      warn_after = {
        exact_failure = 2;
        idempotent_no_progress = 2;
        same_tool_failure = 3;
      };
      warnings_enabled = true;
    };
    tool_output = {
      max_bytes = 50000;
      max_line_length = 2000;
      max_lines = 2000;
    };
    tools = {
      tool_search = {
        enabled = "auto";
        max_search_limit = 20;
        search_default_limit = 5;
        threshold_pct = 10;
      };
    };
    toolsets = [ "hermes-cli" ];
    tts = {
      edge = {
        voice = "en-US-AriaNeural";
      };
      elevenlabs = {
        model_id = "eleven_multilingual_v2";
        voice_id = "pNInz6obpgDQGcFmaJgB";
      };
      mistral = {
        model = "voxtral-mini-tts-2603";
        voice_id = "c69964a6-ab8b-4f8a-9465-ec0925096ec8";
      };
      neutts = {
        device = "cpu";
        model = "neuphonic/neutts-air-q4-gguf";
        ref_audio = "";
        ref_text = "";
      };
      openai = {
        model = "gpt-4o-mini-tts";
        voice = "alloy";
      };
      piper = {
        voice = "en_US-lessac-medium";
      };
      provider = "openai";
      use_gateway = true;
      xai = {
        bit_rate = 128000;
        language = "en";
        sample_rate = 24000;
        voice_id = "eve";
      };
    };
    unauthorized_dm_behavior = "pair";
    updates = {
      backup_keep = 5;
      non_interactive_local_changes = "stash";
      pre_update_backup = false;
    };
    voice = {
      auto_tts = false;
      beep_enabled = true;
      max_recording_seconds = 120;
      record_key = "ctrl+b";
      silence_duration = 3.0;
      silence_threshold = 200;
      voice_chat_mode = "chained";
    };
    web = {
      backend = "firecrawl";
      extract_backend = "";
      search_backend = "";
      use_gateway = true;
    };
    webapp = {
      enabled = true;
    };
    whatsapp = { };
    x_search = {
      retries = 2;
      timeout_seconds = 180;
    };
  };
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

      "config.yaml" = builtins.toJSON telshaHermesRootConfig;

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
