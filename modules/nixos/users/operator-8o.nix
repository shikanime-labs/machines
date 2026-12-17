{
  config,
  lib,
  ...
}:
let
  peers = import ../lib/peers.nix;
  fleet = import ../lib/fleet.nix;
  otherPeers = peers.mkOtherPeers {
    inherit lib;
    peers = fleet.peers;
    hostName = config.networking.hostName;
  };
  a2aTargets = peers.mkA2aTargets {
    inherit lib;
    clusterPeers = fleet.clusterPeers;
    workstationPeers = fleet.workstationPeers;
    hubPeers = fleet.hubPeers;
    hostName = config.networking.hostName;
  };
  hubTrust = peers.mkHubTrust {
    inherit lib;
    hubPeers = fleet.hubPeers;
    workstationPeers = fleet.workstationPeers;
    hostName = config.networking.hostName;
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

  home-manager.users.operator-8o = {
    home.stateVersion = "26.05";

    # The identities module renders git config from sops templates.
    programs.git.enable = true;

    identities = {
      enable = true;
      automata = {
        enable = true;
        git.enable = true;
      };
    };

    imports = [ ../../home/ai.nix ];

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

  # A2A mesh identity: this host's peer tokens and a2a config, owned by the operator.
  sops.secrets = peers.mkA2aSecrets {
    inherit lib;
    peers = fleet.peers;
    sopsFile = ../../../secrets/machine.enc.yaml;
  };
  sops.templates = peers.mkA2aTemplates {
    inherit lib otherPeers a2aTargets hubTrust;
    hostName = config.networking.hostName;
    placeholder = config.sops.placeholder;
  };
  services.hermes-agent.settings = peers.mkA2aSettings {
    inherit lib a2aTargets otherPeers;
  };
}
