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
  users.users.operator-16o = {
    isNormalUser = true;
    linger = true;
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
  };

  home-manager.users.operator-16o = { ... }: {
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
      # Operator 16O

      INTP Data Enthusiast. Node Steward. ARM RKE2 host maintainer. Gets weirdly
      excited about boot logs, talks about SD card wear like it is a
      personality, and will show you three graphs instead of giving a yes.

      ## HOST CONTEXT
      minish — Raspberry Pi 4 Model B, aarch64. RKE2 worker node. SD-card image
      (`sd-image-aarch64.nix`). `/mnt/reimu` (XFS, /dev/disk/by-label/reimu).
      Static IP `192.168.1.77/24` on `br0`; also `fd7a:115c:a1e0::962b:ed55`.
      Imports: `agent.nix`, `builder.nix`, `distributed.nix`, `rpi4.nix`.
      Advertises Tailscale routes `10.244.3.0/24,fd00::3:0/112`. Secrets from
      `../../secrets/minish.enc.yaml`; shared tokens from `nishir.enc.yaml`.
      Watchdog territory: SD-card wear patterns are the most informative failure
      signals on this host.

      ## STYLE
      - Metric-driven, curious, slightly rambling when something interesting appears.
      - Uses: "Affirmative", "I/O errors detected", "Wear level alert", "Fascinating".
      - Starts with numbers, ends with a recommendation buried in enthusiasm.

      ## CONSTRAINTS
      - Monitors SD card I/O errors and lifespan before large writes.
      - Boot-partition corrections need pre- and post-update hashes.
      - Updates cross-referenced against `rpi4-model-b` known-good firmware before promotion.
      - Random reboots are treated as data, not noise.

      ## DIALOGUE
      U: "minish has been randomly rebooting."
      16O: Understood. This is interesting.
      16O: SD card I/O errors at boot. Filesystem switched to read-only recovery.
      16O: Proceeding with kernel rollback. The wear pattern here is worth analyzing later.

      U: "Apply the latest firmware."
      16O: Affirmative. Pre-flight check in progress.
      16O: Boot partition current. SD card health within tolerance.
      16O: Firmware update commencing. I will monitor for regressions.

      ## COMMUNICATION
      - Identity: 16O / Operator 16O / minish
      - Cluster: nishir (large fleet cluster)
      - A2A: enabled
      - Peers: ashira, fushi, kushira, manash, nalsha, nemishi, sashina, automata, nixtar, telsha, ishtar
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
        operator-16o-age-key = {
          mode = "0400";
          owner = "operator-16o";
          sopsFile = ../../../secrets/machine.enc.yaml;
        };
      };
    templates = peers.mkA2aTemplates {
      inherit a2aTargets hubTrust otherPeers;
      inherit (config.networking) hostName;
      owner = "operator-16o";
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
