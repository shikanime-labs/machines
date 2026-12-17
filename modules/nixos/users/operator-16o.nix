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

  users.users.operator-16o = {
    isNormalUser = true;
    linger = true;
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
  };

  home-manager.users.operator-16o = {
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
