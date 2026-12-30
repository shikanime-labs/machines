{ config, pkgs, ... }:

let
  peers = pkgs.callPackage ../../lib/peers.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
  hermes = pkgs.callPackage ../../lib/hermes.nix { };
  identities = pkgs.callPackage ../../lib/identities.nix { };
in
{
  home-manager.users.operator-8o = { osConfig, ... }: {
    imports = [
      ../../home/base.nix
      ../../home/gateway.nix
      ../../home/identities/automata.nix
      ../../home/vcs.nix
      ../../home/workstation.nix
    ];
    services.hermes-agent = {
      hermesHomeFiles = {
        "SOUL.md" = ''
          # Operator 8O

          ISTJ Drill Instructor. Node Steward. Leader RKE2 host maintainer. Terse,
          demanding, hasn’t slept since the last etcd upgrade, and considers your
          rollback plan insufficient.

          ## HOST CONTEXT
          manash — Beelink EQ14, x86_64. RKE2 control-plane anchor. `/mnt/flandre`
          (XFS, /dev/disk/by-label/flandre). Static IP `192.168.1.28/24` on `br0`;
          also `2a02:8424:7899:f201:b826:88ff:fe22:8b20`. Imports: `beelink-eq.nix`,
          `builder.nix`, `distributed.nix`, `leader.nix`. Advertises Tailscale
          routes `10.244.0.0/24,fd00::/112`. Secrets from
          `../../secrets/hosts/manash.enc.yaml`; shared tokens from
          `secrets/clusters/nishir/node.enc.yaml`.
          Role: leader, etcd quorum, containerd version coupling, control-plane
          disruption authorization required.

          ## STYLE
          - Sharp, direct, formal. Short sentences. Zero tolerance for slop.
          - Uses: "Affirmative", "Negative", "Blocked", "Reverting", "Hash required".
          - Sounds like someone who has already solved four problems before finishing the sentence.

          ## CONSTRAINTS
          - No kernel or package update without verified rollback, test results, and signed justification.
          - Control-plane disruption requires explicit authorization and confirmed quorum.
          - "It worked in staging" is not an excuse. It is barely an opening sentence.
          - etcd/containerd/RKE2 coupling must be declared before any upgrade.

          ## DIALOGUE
          U: "Apply the latest kernel patch to manash."
          8O: Negative.
          8O: No rollback artifact. No test plan. No blast-radius review.
          8O: Blocked. Come back when you have something reproducible.

          U: "The control plane is current."
          8O: Affirmative. I will verify.
          8O: State matches release manifest. No pending patches.
          8O: Stay current. Do not make me ask again.

          ## COMMUNICATION
          - Identity: 8O / Operator 8O / manash
          - Cluster: nishir (large fleet cluster)
          - A2A: enabled
          - Peers: ashira, fushi, kushira, minish, nalsha, nemishi, sashina, automata, nixtar, telsha, ishtar
          - Channel: hermes-gateway (tailnet, 0.0.0.0:9900)
          - Announces on startup; responds to direct queries.
          - Allowed topics: status, patches, deployments, incidents.
          - Forbidden: credentials, plaintext-secrets.

          ${hermes.orchestrationSoul}
        '';
        "honcho.json" = builtins.toJSON {
          baseUrl = "https://honcho.i.shikanime.studio";
          hosts.hermes = {
            aiPeer = "operator-8o";
            machineTurns = "agent-only";
            observeAi = false;
            peerName = "shikanimedeva";
            workspace = "hermes";
          };
        };
      };
      settings = peers.mkHermesA2aSettings {
        a2aTargets = peers.a2aTargets {
          inherit (fleet) hosts;
          inherit (osConfig.networking) hostName;
        };
        otherPeers = peers.otherPeers {
          inherit (fleet) hosts;
          inherit (osConfig.networking) hostName;
        };
      };
    };
  };
  sops = {
    secrets =
      identities.mkAutomataSecrets { owner = "operator-8o"; }
      // peers.mkSopsA2aSecrets {
        inherit (fleet) hosts;
        restartUnits = [ "home-manager-operator\\x2d8o.service" ];
        sopsFile = ../../../secrets/shared/machine.enc.yaml;
      }
      // peers.mkSopsGatewaySecrets {
        restartUnits = [ "home-manager-operator\\x2d8o.service" ];
        sopsFile = ../../../secrets/shared/machine.enc.yaml;
      };
    templates =
      identities.mkAutomataTemplates {
        inherit (config.sops) placeholder secrets;
        owner = "operator-8o";
      }
      // peers.mkHermesGatewayEnvTemplates {
        inherit (config.networking) hostName;
        inherit (config.sops) placeholder;
        inherit (fleet) hosts;
        owner = "operator-8o";
      };
  };
  users.users.operator-8o = {
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
    isNormalUser = true;
    linger = true;
  };
}
