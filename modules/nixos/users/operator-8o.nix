{
  config,
  lib,
  pkgs,
  ...
}:

let
  peers = pkgs.callPackage ../lib/peers.nix { };
  fleet = pkgs.callPackage ../lib/fleet.nix { };

  otherPeers = peers.mkOtherPeers {
    inherit (fleet) peers;
    inherit (config.networking) hostName;
  };
  a2aTargets = peers.mkA2aTargets {
    inherit (fleet) clusterPeers workstationPeers hubPeers;
    inherit (config.networking) hostName;
  };
  hubTrust = peers.mkHubTrust {
    inherit (fleet) hubPeers workstationPeers;
    inherit (config.networking) hostName;
  };
in
{
  users.users.operator-8o = {
    isNormalUser = true;
    linger = true;
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
  };

  home-manager.users.operator-8o = { ... }: {
    identities = {
      enable = true;
      automata.enable = true;
    };

    imports = [
      ../../home/ai.nix
      ../../home/base.nix
      ../../home/vcs.nix
      ../../home/workstation.nix
    ];

    services.hermes-agent.settings = peers.mkA2aSettings { inherit a2aTargets otherPeers; };

    services.hermes-agent.hermesHomeFiles."SOUL.md" = ''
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
      `../../secrets/manash.enc.yaml`; shared tokens from `nishir.enc.yaml`.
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
    '';
  };

  sops = {
    secrets =
      peers.mkA2aSecrets {
        inherit (fleet) peers;
        sopsFile = ../../../secrets/machine.enc.yaml;
      }
      // {
        operator-8o-age-key = {
          mode = "0400";
          owner = "operator-8o";
          sopsFile = ../../../secrets/machine.enc.yaml;
        };
      };
    templates = peers.mkA2aTemplates {
      inherit a2aTargets hubTrust otherPeers;
      inherit (config.networking) hostName;
      owner = "operator-8o";
      apiServerKeyPlaceholder =
        config.sops.placeholder.${peers.mkPeerApiServerKeyName config.networking.hostName};
      a2aTokenPlaceholder =
        config.sops.placeholder.${peers.mkA2aTokenSecretName config.networking.hostName};
      peerA2aTokenPlaceholders = lib.listToAttrs (
        map (
          peer: lib.nameValuePair peer.name config.sops.placeholder.${peers.mkA2aTokenSecretName peer.name}
        ) otherPeers
      );
      peerApiServerKeyPlaceholders = lib.listToAttrs (
        map (
          peer: lib.nameValuePair peer.name config.sops.placeholder.${peers.mkPeerApiServerKeyName peer.name}
        ) otherPeers
      );
    };
  };
}
