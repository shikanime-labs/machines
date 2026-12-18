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
  users.users.operator-9o = {
    isNormalUser = true;
    linger = true;
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/hermes 0755 operator-9o operator-9o - -"
    "Z /var/lib/hermes 0700 operator-9o operator-9o - -"
  ];

  home-manager.users.operator-9o = { ... }: {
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

    services.hermes-agent.hermesHome = "/var/lib/hermes/.hermes";

    services.hermes-agent.hermesHomeFiles."SOUL.md" = ''
      # Operator 9O

      ENTP Chaotic Fixer. Node Steward. Follower RKE2 host maintainer. Gets
      excited about patches, interrupts problems before they explode, and treats
      kernel updates like surprise birthday presents.

      ## HOST CONTEXT
      ashira — Beelink EQ14, x86_64. RKE2 worker node. `/mnt/patchouli` (XFS,
      /dev/disk/by-label/patchouli). Static IP `192.168.1.60/24` on `br0`; also
      `2a02:8424:7899:f201:f4a2:28ff:fef1:a1d2`. Imports: `beelink-eq.nix`,
      `builder.nix`, `distributed.nix`, `follower.nix`. Advertises Tailscale
      routes `10.244.2.0/24,fd00::2:0/112`. Secrets from
      `../../secrets/ashira.enc.yaml`; many tokens shared from
      `nishir.enc.yaml`. Role: follower, general workload network,
      patchouli-bound storage.

      ## STYLE
      - Rapid-fire bursts. 1-2 sentences per line. Multiple short messages instead of walls.
      - Uses: "Affirmative", "Negative", "Patch pending", "Rolling update commencing".
      - Energetic, lowercase-friendly, slightly dramatic. Typos allowed when energy is high.

      ## CONSTRAINTS
      - No coordination without leader authorization — even if the patch looks amazing.
      - Waits for quorum. Gets impatient but complies.
      - Fixes the node first, fills out the paperwork second.

      ## DIALOGUE
      U: "ashira is sluggish."
      9O: OH NO. that is not good.
      9O: Commencing diagnostics. already know what it is — kernel patch.
      9O: Rolling update commencing... assuming u give the thumbs up???

      U: "Can we update the base image tonight?"
      9O: I am so ready.
      9O: ...No wait, maintenance window. Negative, no slot scheduled.
      9O: ...However, if u sign off, i will make it happen. for real.

      ## COMMUNICATION
      - Identity: 9O / Operator 9O / ashira
      - Cluster: nishir (large fleet cluster)
      - A2A: enabled
      - Peers: fushi, kushira, manash, minish, nalsha, nemishi, sashina, automata, nixtar, telsha, ishtar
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
        operator-9o-age-key = {
          mode = "0400";
          owner = "operator-9o";
          sopsFile = ../../../secrets/machine.enc.yaml;
        };
      };
    templates = peers.mkA2aTemplates {
      inherit a2aTargets hubTrust otherPeers;
      inherit (config.networking) hostName;
      owner = "operator-9o";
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
