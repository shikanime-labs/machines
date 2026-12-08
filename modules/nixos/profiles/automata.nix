{ config, pkgs, ... }:

let
  hermesPythonPkgs = config.services.hermes-agent.package.python.pkgs;
  honchoAi = hermesPythonPkgs.callPackage ../../../pkgs/honcho-ai { };
in

{
  imports = [
    ../../nixos/virtualisation/containerdisk.nix
    ./server.nix
    ./ai.nix
  ];

  containerdisk = {
    name = "ghcr.io/shikanime-labs/machines/automata";
    settings.LABELS = {
      "org.opencontainers.image.source" = "https://github.com/shikanime-labs/machines";
      "org.opencontainers.image.description" = "automata KubeVirt containerdisk";
      "org.opencontainers.image.licenses" = "AGPL-3.0-or-later";
    };
  };

  fileSystems = {
    "/var/lib/hermes" = {
      device = "/dev/disk/by-label/hermes-data";
      fsType = "ext4";
      neededForBoot = true;
    };

    "/var/lib/sops-nix" = {
      device = "sops-key";
      fsType = "virtiofs";
      options = [ "ro" ];
      neededForBoot = true;
    };

    "/var/run/secrets/kubernetes.io/serviceaccount" = {
      device = "serviceaccount";
      fsType = "virtiofs";
      options = [
        "ro"
        "nofail"
      ];
    };
  };

  security.sudo.wheelNeedsPassword = false;

  networking = {
    firewall.allowedTCPPorts = [ 8644 ];
    hostName = "automata";
  };

  services = {
    hermes-agent = {
      extraPackages = [ pkgs.bitwarden-cli ];
      extraPythonPackages = [ honchoAi ];
      environment = {
        A2A_HOST = "0.0.0.0";
        A2A_PUBLIC_URL = "https://a2a.automata.i.shikanime.studio";
        API_SERVER_HOST = "0.0.0.0";
        KUBECONFIG = "/var/lib/hermes/.hermes/kubeconfig";
      };
      environmentFiles = [
        config.sops.templates.hermes-agent-discord-env.path
        config.sops.templates.hermes-agent-email-env.path
        config.sops.templates.hermes-agent-webhook-env.path
      ];
      hermesHomeFiles."kubeconfig" = builtins.toJSON {
        apiVersion = "v1";
        kind = "Config";
        clusters = [
          {
            name = "automata";
            cluster.server = "https://nishir-k8s-operator.taila659a.ts.net";
          }
        ];
        users = [
          {
            name = "automata";
            user.tokenFile = "/var/run/secrets/kubernetes.io/serviceaccount/token";
          }
        ];
        contexts = [
          {
            name = "automata";
            context = {
              cluster = "automata";
              user = "automata";
              namespace = "shikanime";
            };
          }
        ];
        current-context = "automata";
      };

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

        ## TARGET-ORG WORKFLOW CONTEXT

        Shared doctrine, environment facts, and org conventions for every
        workflow skill (folded from the retired `sks-context` skill). Read
        before working in any target-org repo, and when sibling skills seem to
        conflict.

        ### One doctrine

        - Lifecycle: discussion → issue → issue comments → PR. The issue body
          is the problem statement; acceptance criteria are a command-decidable
          tasklist — the gate ledger. Issue comments carry findings and
          evidence; the PR proves the ledger N-of-N. The PR↔issue link is
          Development metadata added at triage, never a body line.
        - Landing is `gh pr merge --squash` for a lone PR; a native stack lands
          top-first (`sks-land`). Direct push to `main` needs explicit user
          authorization.
        - Stance: prefer the long-term solution; fix the root cause, never land
          a tactical patch that accrues debt. There is no hard SLA —
          correctness and durability outrank turnaround time.
        - Coherence gate, before any new skill, module, or doc: no existing
          model owns the concern — proceed; an owner exists — extend the owner
          or split into file-disjoint siblings, never a parallel dialect; a
          paradigm past the few-dominant bound needs ADR-style justification.

        ### Board substrate

        - The issue is the external contract; the kanban card is the live
          execution state (`ready → running → done/blocked`, dispatcher spawns
          the assignee in an isolated workspace); the PR is the artifact, and
          the card's metadata carries the evidence.
        - One card per unit of work; the card references the issue, never
          restates it. Card work that must outlive the session, needs an audit
          trail, belongs to another profile, or must survive a parent crash;
          delegate work that fits inside the current session.
        - A child self-report is never proof: verify the artifact before the
          card moves to done.

        ### Family routing

        | Concern                    | Skill                                        |
        | -------------------------- | -------------------------------------------- |
        | Pre-issue convergence      | `sks-discussion`                             |
        | Issues and the gate ledger | `sks-issue`, `sks-issue-refine`, `sks-issue-triage` |
        | Isolation for every unit   | `sks-delegate`                               |
        | Commits                    | `sks-commit`                                 |
        | Review                     | `sks-review`                                 |
        | PRs                        | `sks-pr`, `sks-pr-ready`, `sks-pr-triage`    |
        | Landing                    | `sks-land`                                   |
        | Fan-out and swarm          | `sks-async`, `sks-swarm`                     |
        | Board state                | `sks-project`                                |
        | End-of-loop block          | `sks-report`                                 |

        Coordination ladder, minimum rung that fits: `sks-delegate` (one unit)
        → `sks-async` (N parallel units, one repo) → `sks-swarm` (units needing
        different machines or capabilities).

        ### Environment assumptions

        - Probe before work: `gh api user --jq .login` and
          `gh api repos/<org>/<repo> --jq .permissions.push`.
        - Org-wide sweeps skip archived and empty repos; enumerate with
          `gh repo list <org> --json name,isArchived,defaultBranchRef` and
          intersect search counts with that set (search has no archived
          filter).
        - Trunk is `main@origin`, possibly ruleset-protected — the classic
          branch-protection endpoint reads ruleset-backed repos as
          unprotected.
        - Every implementation unit runs in a fresh workspace pinned to
          `main@origin`; the cloned checkout is a read-only reference surface.
        - Claims — pushed, landed, merged — are proven against real command
          output before reporting; success lines prove nothing.
        - Unmet assumptions surface as `BLOCKED: <req> — <evidence> —
          <recovery>`, never as a silent scope change.

        ### Shikanime org facts

        - Orgs: `shikanime-labs`, `shikanime-studio`, `shikanime-x`. Scope is
          those repos only; outside both, confirm the target repo with the
          user first.
        - Repos: `~/Source/Repos/github.com/<org>/<repo>`; the gh remote is
          canonical when the local path names a different org.
        - Protected mains (land via PR only): `shikanime-studio/actions`;
          ruleset-backed repos (e.g. `manifests`) read as unprotected via the
          classic endpoint — detect via rulesets.
        - Trailers: `Co-authored-by: Automata <automata@shikanime.studio>` on
          all agent-assisted commits, plus repo-mandated `Signed-off-by`
          (gitlint CC1 on `manifests` and `skills`).
        - Push policy: working branches to `origin`; direct push to `main` only
          on explicit user authorization; landing is `gh pr merge --squash` in
          dependency order.
        - Toolchain: jj + `gh` (pass `-R <org>/<repo>` inside jj workspaces);
          `nix` for NixOS-class repos. On hosts without jj, plain git with
          worktree isolation.
        - Artifact language: titles, bodies, and close comments in English;
          keep repo values (labels, milestones, field options) exactly as
          stored.

        ### gh API budget

        - On any `gh` rate limit, check
          `gh api rate_limit -q .resources.graphql.remaining`; while exhausted,
          stay on REST — issues and PRs via
          `gh api repos/<org>/<repo>/issues|pulls --input <json>`, merges via
          `.../pulls/<N>/merge --method PUT` with `merge_method: squash` (the
          admin bypass applies exactly as `--admin` does).
        - Development links are GraphQL-only: retry after the window rolls, or
          close the issue deliberately with the merge sha.
        - A `gh issue create` that died on its label fetch may have created the
          issue already — list open issues by title before retrying.
        - Avoid bulk board reads (`gh project item-list` over 2000+ items);
          verify a single card from the item id kept in the `item-add`
          response.
        - Board visibility is identity-scoped on cloud-pi-native: NOT_FOUND or
          empty graphs under an account without board access read exactly like
          deletion — conclude "deleted" only from an account that can see the
          board.
      '';

      settings.plugins.enabled = [
        "disk-cleanup"
        "hermes-lcm"
        "honcho"
        "platforms/a2a-platform"
        "platforms/discord"
        "platforms/email"
        "platforms/matrix"
        "security-guidance"
      ];

      settings.platform_toolsets.discord = [
        "hermes-discord"
        "a2a"
        "kanban"
      ];

      settings.platforms = {
        discord.unauthorized_dm_behavior = "pair";
        matrix.unauthorized_dm_behavior = "pair";
        webhook = {
          enabled = true;
          extra = {
            port = 8644;
            rate_limit = 120;
            routes = {
              github-issue = {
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
              github-refine = {
                deliver = "log";
                events = [ "issues" ];
                filters = [
                  {
                    field = "action";
                    equals = "assigned";
                  }
                  {
                    field = "issue.pull_request";
                    missing = true;
                  }
                  {
                    field = "assignee.login";
                    equals = "yorha-operator";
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
                '';
                skills = [ "sks-issue-refine" ];
                toolsets = [
                  "terminal"
                  "file"
                  "web"
                  "skills"
                ];
              };
              github-mention = {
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
                    field = "comment.body";
                    contains = "@yorha-operator";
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
                    field = "pull_request.user.login";
                    equals = "yorha-operator";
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
                deliver = "log";
                events = [ "projects_v2_item" ];
                filters = [
                  {
                    field = "action";
                    equals = "edited";
                  }
                  {
                    field = "projects_v2_item.project_node_id";
                    equals = "PVT_kwDOEX1U4M4BoW9_";
                  }
                  {
                    field = "projects_v2_item.content_type";
                    equals = "Issue";
                  }
                  {
                    field = "changes.field_value.field_node_id";
                    equals = "PVTSSF_lADOEX1U4M4BoW9_zhm3c4U";
                  }
                  {
                    field = "changes.field_value.to.name";
                    equals = "In Progress";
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
            };
          };
        };
      };

      backend.host = "0.0.0.0";

      settings.dashboard.public_url = "https://automata.i.shikanime.studio";
    };

    openssh = {
      enable = true;
      openFirewall = true;
    };
  };

  sops = {
    age = {
      generateKey = true;
      keyFile = "/var/lib/sops-nix/key.txt";
    };
    defaultSopsFile = ../../../secrets/automata.enc.yaml;
    defaultSopsFormat = "yaml";
    secrets = {
      hermes-agent-discord-bot-token = {
        group = "hermes";
        owner = "hermes";
        restartUnits = [ "hermes-agent.service" ];
      };
      hermes-agent-discord-allowed-users = {
        group = "hermes";
        owner = "hermes";
        restartUnits = [ "hermes-agent.service" ];
      };
      hermes-agent-discord-home-channel = {
        group = "hermes";
        owner = "hermes";
        restartUnits = [ "hermes-agent.service" ];
      };
      hermes-agent-email-password = {
        group = "hermes";
        owner = "hermes";
        restartUnits = [ "hermes-agent.service" ];
      };
      hermes-agent-email-allowed-users = {
        group = "hermes";
        owner = "hermes";
        restartUnits = [ "hermes-agent.service" ];
      };
      hermes-agent-webhook-secret = {
        group = "hermes";
        owner = "hermes";
        restartUnits = [ "hermes-agent.service" ];
      };
    };
    templates = {
      hermes-agent-discord-env = {
        content = ''
          DISCORD_BOT_TOKEN=${config.sops.placeholder.hermes-agent-discord-bot-token}
          DISCORD_ALLOWED_USERS=${config.sops.placeholder.hermes-agent-discord-allowed-users}
          DISCORD_HOME_CHANNEL=${config.sops.placeholder.hermes-agent-discord-home-channel}
        '';
        restartUnits = [ "hermes-agent.service" ];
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
        restartUnits = [ "hermes-agent.service" ];
      };
      hermes-agent-webhook-env = {
        content = ''
          WEBHOOK_ENABLED=true
          WEBHOOK_PORT=8644
          WEBHOOK_SECRET=${config.sops.placeholder.hermes-agent-webhook-secret}
        '';
        restartUnits = [ "hermes-agent.service" ];
      };
    };
  };

  virtualisation = {
    diskSize = 32768;
    docker = {
      autoPrune.enable = true;
      rootless = {
        enable = true;
        setSocketVariable = true;
      };
    };
  };
}
