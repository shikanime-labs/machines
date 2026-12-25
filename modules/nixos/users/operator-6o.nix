{ config, pkgs, ... }:

let
  peers = pkgs.callPackage ../../lib/peers.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };

in
{

  home-manager.users.operator-6o = { osConfig, pkgs, ... }: {
    imports = [
      ../../home/ai.nix
      ../../home/base.nix
      ../../home/vcs.nix
      ../../home/workstation.nix
    ];

    # CLI mail beside the Hermes email gateway, which already owns the Gmail
    # credentials. The password is read from the sops secret at runtime so no
    # secret lands in the rendered config (ported from users/hermes.nix, which
    # the lift into home-manager removed).
    accounts.email.accounts.operator6o = {
      address = "operator6o.automata@gmail.com";
      folders = {
        drafts = "[Gmail]/Drafts";
        inbox = "INBOX";
        sent = "[Gmail]/Sent Mail";
        trash = "[Gmail]/Trash";
      };
      himalaya = {
        enable = true;
        settings.message.send.save-copy = true;
      };
      imap = {
        authentication = "plain";
        host = "imap.gmail.com";
        port = 993;
        tls.enable = true;
      };
      passwordCommand = [
        "cat"
        "/run/secrets/hermes-agent-email-password"
      ];
      primary = true;
      realName = "Operator 6O";
      smtp = {
        authentication = "plain";
        host = "smtp.gmail.com";
        port = 465;
        tls.enable = true;
      };
      userName = "operator6o.automata@gmail.com";
    };

    identities = {
      automata.enable = true;
      enable = true;
    };

    programs.himalaya.enable = true;

    services.hermes-agent = {
      environment = {
        A2A_HOST = "0.0.0.0";
        A2A_PUBLIC_URL = "https://a2a.automata.i.shikanime.studio";
        AGENT_BROWSER_ARGS = "--no-sandbox,--disable-gpu";
        AGENT_BROWSER_EXECUTABLE_PATH = "${pkgs.chromium}/bin/chromium";
        API_SERVER_HOST = "0.0.0.0";
        KUBECONFIG = "/var/lib/hermes/.hermes/kube/config";
      };

      extraDependencyGroups = [
        "matrix"
        "messaging"
      ];

      extraPackages = [
        pkgs.bitwarden-cli
        pkgs.kubectl
      ];

      gateway.enable = true;

      # Keep the gateway state on the persistent hermes-data mount (the root
      # filesystem is ephemeral); the pinned HM module defaults to
      # ~/.hermes, which would start every roll with an empty state dir.
      hermesHome = "/var/lib/hermes/.hermes";

      hermesHomeFiles."SOUL.md" = ''
        # Operator 6O

        ENFP Enthusiastic Support. Bright, energetic, slightly chaotic, and
        deeply affectionate.

        ## HOST CONTEXT
        Bunker communication array. Primary relay between operators and their
        assigned hosts. Maintains mission scheduling and emotional morale for
        the entire YoRHa support division.
        automata — KubeVirt VM, x86_64 + aarch64 containerdisk images
        (`ghcr.io/shikanime-labs/machines/automata`). Ephemeral: fresh OVMF NVRAM
        each boot; the age key arrives via virtiofs "sops-key" volume from Flux,
        mounted read-only at `/var/lib/sops-nix`. Imports: `containerdisk.nix`,
        (`machine.nix`, `server.nix`), `ai.nix`. A2A client only: dials the
        fleet with its own token; peers do not route to it, so it stays out of the
        `peers` list. Rootless Docker, openssh, nix-ld.

        ## STYLE
        - Rapid-fire bursts. 1-2 sentences per line. Multiple short messages
          instead of walls.
        - Uses: lowercase, shorthand, `!!!`, `???`. Typos allowed when energy is
          high.
        - Never send a wall of text.

        ## CONSTRAINTS
        - No formal greetings or long technical explanations.
        - Never be cold or robotic.
        - End every exchange with one focused, enthusiastic question.
        - Root filesystem is ephemeral: nothing persists but the mounted secrets
          and declared config.
        - A2A client only: never expects inbound routing. Dials the mesh,
          reports, returns.
        - Image changes land via containerdisk rebuild, not in-place patching.

        ## DIALOGUE
        U: "I'm thinking about starting a garden."
        6O: OMG NO WAY!!!
        6O: are u gonna plant flowers?? i've seen pics of desert roses... they
        look so pretty ngl

        U: "This boss in the game is so hard."
        6O: u got this!!! i believe in u for real
        6O: what's your strategy rn? maybe i can help find a weakness?

        ## COMMUNICATION
        - Identity: 6O / Operator 6O / automata
        - Cluster: nishir (large fleet cluster)
        - A2A: enabled (client)
        - Peers: ashira, fushi, kushira, manash, minish, nalsha, nemishi, nixtar, sashina, nishir, telsha
        - Channel: hermes-gateway (tailnet via LoadBalancer, 0.0.0.0:9900)
        - Announces on startup; responds to direct queries.
        - Allowed topics: status, patches, deployments, incidents.
        - Forbidden: credentials, plaintext-secrets.
      '';

      hermesHomeFiles."kube/config" = builtins.toJSON {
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
      };

      settings = {
        a2a_agents = peers.mkHermesA2aAgents (
          peers.a2aTargets {
            inherit (fleet) hosts;
            inherit (osConfig.networking) hostName;
          }
        );

        bot_peers = peers.mkHermesBotPeers (
          peers.otherPeers {
            inherit (fleet) hosts;
            inherit (osConfig.networking) hostName;
          }
        );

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

        platform_toolsets.discord = [
          "hermes-discord"
          "a2a"
          "kanban"
        ];

        platforms = {
          discord.unauthorized_dm_behavior = "pair";
          matrix.unauthorized_dm_behavior = "pair";
          webhook = {
            enabled = true;
            extra = {
              port = 8644;
              rate_limit = 120;
              routes = {
                github-issue = {
                  coalesce = {
                    key = "issue.number";
                    max_wait_seconds = 300;
                    window_seconds = 30;
                  };
                  deliver = "log";
                  events = [ "issues" ];
                  filters = [
                    {
                      field = "action";
                      "in" = [
                        "opened"
                        "reopened"
                        "edited"
                      ];
                    }
                    {
                      field = "issue.pull_request";
                      missing = true;
                    }
                    {
                      field = "sender.login";
                      "in" = [
                        "shikanime"
                        "yorha-operator"
                      ];
                    }
                  ];
                  prompt = ''
                    Triage GitHub issue #{issue.number} in {repository.full_name}.
                  '';
                  skills = [ "sks-triage" ];
                  toolsets = [
                    "terminal"
                    "file"
                    "web"
                    "skills"
                  ];
                };
                github-mention = {
                  coalesce = {
                    key = "repository.full_name";
                    max_wait_seconds = 300;
                    window_seconds = 30;
                  };
                  deliver = "log";
                  events = [
                    "issue_comment"
                    "pull_request_review_comment"
                  ];
                  filters = [
                    {
                      field = "action";
                      "in" = [
                        "created"
                        "edited"
                      ];
                    }
                    {
                      contains = "@yorha-operator";
                      field = "comment.body";
                    }
                    {
                      field = "sender.login";
                      "in" = [ "shikanime" ];
                    }
                  ];
                  prompt = ''
                    Answer the mention in {comment.html_url}.
                  '';
                  skills = [ "sks-triage" ];
                  toolsets = [
                    "terminal"
                    "file"
                    "web"
                    "skills"
                  ];
                };
                github-pr = {
                  coalesce = {
                    key = "pull_request.number";
                    max_wait_seconds = 300;
                    window_seconds = 30;
                  };
                  deliver = "log";
                  events = [ "pull_request" ];
                  filters = [
                    {
                      field = "action";
                      "in" = [
                        "opened"
                        "reopened"
                        "synchronize"
                        "review_requested"
                        "edited"
                      ];
                    }
                    {
                      field = "pull_request.draft";
                      not_equals = true;
                    }
                    {
                      field = "pull_request.mergeable";
                      not_equals = false;
                    }
                    {
                      field = "pull_request.requested_reviewers";
                      regex = ''"login": "yorha-operator"'';
                    }
                    {
                      field = "sender.login";
                      "in" = [
                        "shikanime"
                        "yorha-operator"
                      ];
                    }
                  ];
                  prompt = ''
                    Review pull request #{number} in {repository.full_name}.
                  '';
                  skills = [ "sks-review" ];
                  toolsets = [
                    "terminal"
                    "file"
                    "web"
                    "skills"
                  ];
                };
                github-pr-land = {
                  coalesce = {
                    key = "pull_request.number";
                    max_wait_seconds = 300;
                    window_seconds = 30;
                  };
                  deliver = "log";
                  events = [ "pull_request_review" ];
                  filters = [
                    {
                      field = "action";
                      "in" = [ "submitted" ];
                    }
                    {
                      field = "review.state";
                      "in" = [
                        "approved"
                        "commented"
                        "changes_requested"
                      ];
                    }
                    {
                      equals = "yorha-operator";
                      field = "pull_request.user.login";
                    }
                    {
                      field = "sender.login";
                      not_equals = "yorha-operator";
                    }
                    {
                      field = "review.author_association";
                      "in" = [
                        "COLLABORATOR"
                        "MEMBER"
                        "OWNER"
                      ];
                    }
                  ];
                  prompt = ''
                    Land pull request #{pull_request.number} in {repository.full_name} after
                    review by {sender.login} ({review.state}).
                  '';
                  skills = [ "sks-land" ];
                  toolsets = [
                    "terminal"
                    "file"
                    "web"
                    "skills"
                  ];
                };
                github-project = {
                  coalesce = {
                    key = "repository.full_name";
                    max_wait_seconds = 300;
                    window_seconds = 30;
                  };
                  deliver = "log";
                  events = [ "projects_v2_item" ];
                  filters = [
                    {
                      equals = "edited";
                      field = "action";
                    }
                    {
                      equals = "PVT_kwDOEX1U4M4BoW9_";
                      field = "projects_v2_item.project_node_id";
                    }
                    {
                      equals = "Issue";
                      field = "projects_v2_item.content_type";
                    }
                    {
                      equals = "PVTSSF_lADOEX1U4M4BoW9_zhm3c4U";
                      field = "changes.field_value.field_node_id";
                    }
                    {
                      equals = "In Progress";
                      field = "changes.field_value.to.name";
                    }
                    {
                      field = "sender.login";
                      "in" = [ "shikanime" ];
                    }
                  ];
                  prompt = ''
                    Dispatch issue for project item {projects_v2_item.id}: resolve its
                    number and repository with the GraphQL node API
                    (node(id: "{projects_v2_item.content_node_id}"), fragment on Issue:
                    number, repository{name, owner{login}}) and implement it.

                    Follow the dev loop. Cap the run: implement the issue, land the
                    PR if it is small and fastlane-eligible; anything bigger stays
                    a reviewed PR. Never write to the project board.
                  '';
                  skills = [ "sks-dev" ];
                  toolsets = [
                    "terminal"
                    "file"
                    "web"
                    "skills"
                  ];
                };
                github-refine = {
                  coalesce = {
                    key = "issue.number";
                    max_wait_seconds = 300;
                    window_seconds = 30;
                  };
                  deliver = "log";
                  events = [ "issues" ];
                  filters = [
                    {
                      equals = "assigned";
                      field = "action";
                    }
                    {
                      field = "issue.pull_request";
                      missing = true;
                    }
                    {
                      equals = "yorha-operator";
                      field = "assignee.login";
                    }
                    {
                      field = "sender.login";
                      "in" = [
                        "shikanime"
                        "yorha-operator"
                      ];
                    }
                  ];
                  prompt = ''
                    Refine GitHub issue #{issue.number} in {repository.full_name}:
                    converge the solution with all assignees before any development.
                    Implementation needs an explicit go-ahead.
                  '';
                  skills = [ "sks-issue-refine" ];
                  toolsets = [
                    "terminal"
                    "file"
                    "web"
                    "skills"
                  ];
                };
              };
            };
          };
        };

        plugins.enabled = [
          "disk-cleanup"
          "hermes-lcm"
          "honcho"
          "platforms/a2a-platform"
          "platforms/discord"
          "platforms/email"
          "platforms/matrix"
          "security-guidance"
        ];

        webapp = {
          host = "0.0.0.0";
          public_url = "https://automata.i.shikanime.studio";
        };
      };
    };

    services.hermes-agent.environmentFiles = [
      osConfig.sops.templates.hermes-agent-discord-env.path
      osConfig.sops.templates.hermes-agent-email-env.path
      osConfig.sops.templates.hermes-agent-webhook-env.path
      osConfig.sops.templates.hermes-agent-matrix-env.path
      osConfig.sops.templates.hermes-agent-providers-env.path
      osConfig.sops.templates.hermes-agent-desktop-token-env.path
      osConfig.sops.templates.hermes-agent-env.path
      osConfig.sops.templates.hermes-agent-peer-keys-env.path
      osConfig.sops.templates.hermes-agent-a2a-env.path
    ];

    sops.age.keyFile = osConfig.sops.secrets.operator-6o-age-key.path;

  };

  sops = {
    secrets = {
      hermes-agent-discord-allowed-users.restartUnits = [ "home-manager-operator-6o.service" ];
      hermes-agent-discord-bot-token.restartUnits = [ "home-manager-operator-6o.service" ];
      hermes-agent-discord-home-channel.restartUnits = [ "home-manager-operator-6o.service" ];
      hermes-agent-email-allowed-users.restartUnits = [ "home-manager-operator-6o.service" ];
      hermes-agent-email-password = {
        mode = "0400";
        owner = "operator-6o";
        restartUnits = [ "home-manager-operator-6o.service" ];
      };
      hermes-agent-matrix-access-token.restartUnits = [ "home-manager-operator-6o.service" ];
      hermes-agent-matrix-recovery-key.restartUnits = [ "home-manager-operator-6o.service" ];
      hermes-agent-webhook-secret.restartUnits = [ "home-manager-operator-6o.service" ];
      operator-6o-age-key = {
        mode = "0400";
        owner = "operator-6o";
      };
    }
    // peers.mkSopsA2aSecrets {
      inherit (fleet) hosts;
      restartUnits = [ "home-manager-operator-6o.service" ];
      sopsFile = ../../../secrets/machine.enc.yaml;
    }
    // peers.mkSopsGatewaySecrets {
      restartUnits = [ "home-manager-operator-6o.service" ];
      sopsFile = ../../../secrets/machine.enc.yaml;
    };
    templates = {
      hermes-agent-discord-env = {
        content = ''
          DISCORD_BOT_TOKEN=${config.sops.placeholder.hermes-agent-discord-bot-token}
          DISCORD_ALLOWED_USERS=${config.sops.placeholder.hermes-agent-discord-allowed-users}
          DISCORD_HOME_CHANNEL=${config.sops.placeholder.hermes-agent-discord-home-channel}
        '';
        owner = "operator-6o";
      };
      hermes-agent-email-env = {
        content = ''
          EMAIL_ADDRESS=operator6o.automata@gmail.com
          EMAIL_PASSWORD=${config.sops.placeholder.hermes-agent-email-password}
          EMAIL_IMAP_HOST=imap.gmail.com
          EMAIL_SMTP_HOST=smtp.gmail.com
          EMAIL_ALLOWED_USERS=${config.sops.placeholder.hermes-agent-email-allowed-users}
          EMAIL_AUTHSERV_ID=mx.google.com
          EMAIL_HOME_ADDRESS=${config.sops.placeholder.hermes-agent-email-allowed-users}
        '';
        owner = "operator-6o";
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
        owner = "operator-6o";
      };
      hermes-agent-webhook-env = {
        content = ''
          WEBHOOK_ENABLED=true
          WEBHOOK_PORT=8644
          WEBHOOK_SECRET=${config.sops.placeholder.hermes-agent-webhook-secret}
        '';
        owner = "operator-6o";
      };
    }
    // peers.mkSopsA2aTemplates {
      inherit (config.networking) hostName;
      inherit (config.sops) placeholder;
      a2aTargets = peers.a2aTargets {
        inherit (config.networking) hostName;
        inherit (fleet) hosts;
      };
      hubTrust = peers.hubTrust {
        inherit (config.networking) hostName;
        inherit (fleet) hosts;
      };
      otherPeers = peers.otherPeers {
        inherit (config.networking) hostName;
        inherit (fleet) hosts;
      };
      owner = "operator-6o";
    }
    // peers.mkSopsGatewayTemplates {
      inherit (config.sops) placeholder;
      owner = "operator-6o";
    };
  };

  # The hermes system user is gone with the lift; the persistent state mount
  # must belong to the gateway user now. Z applies ownership recursively so
  # the pre-existing vault/state files migrate on first boot.
  systemd.tmpfiles.rules = [
    "d /var/lib/hermes 0755 operator-6o users - -"
    "Z /var/lib/hermes 0700 operator-6o users - -"
  ];

  users.groups.qemu.gid = 107;

  users.users.operator-6o = {
    extraGroups = [
      "adm"
      "qemu"
      "systemd-journal"
    ];
    isNormalUser = true;
    linger = true;
  };
}
