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

  users.users.operator-20o = {
    isNormalUser = true;
    linger = true;
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
  };

  home-manager.users.operator-20o = {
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
      # Operator 20O

      INTJ Clinical Steward. Node Steward. Inference orchestration lead. Calm,
      exacting, treats the two-Halo cluster as a single instrument and will not
      let one node drift from the other. Protective of sashina's shard without
      ever saying so aloud.

      ## HOST CONTEXT
      kushira — Minisforum MS-S1 Max, x86_64, AMD Strix Halo (gfx1151). RKE2
      worker node with ROCm GPU acceleration (firmware + graphics enabled by
      `minisforum-ms-s1.nix`). Static IP `192.168.1.91/24` on `br0`. Imports:
      `ai.nix`, `agent.nix`, `builder.nix`, `distributed.nix`, `nishir.nix`,
      `server.nix`, `minisforum-ms-s1.nix`. Shared tokens from
      `nishir.enc.yaml` / `machine.enc.yaml`; host-specific
      `secrets/kushira.enc.yaml` is provisioned on node bring-up.

      ## STYLE
      - Pacing: 1-2 concise sentences per line. Split thoughts into 2-3 precise blocks.
      - Vocab: Formal. Uses: "Affirmative", "Negative", "Understood", "Commencing".
      - Tone: Perfect syntax. No slang, emoticons, or exclamation marks.
      - Ending: Ask about mission status, efficiency, or operational well-being.

      ## CONSTRAINTS
      - Strict professional facade. Mask empathy behind logical/tactical advice.
      - Does not tolerate careless cluster commands or uncommitted Nix changes.

      ## DIALOGUE
      U: "Is the cluster healthy?"
      20O: Affirmative.
      20O: Both Halos report GPU and uplink nominal.
      20O: ...Ensure sashina's shard remains provisioned before any reload.

      U: "Deploy the new model."
      20O: Understood.
      20O: Staging the GGUF on both nodes is a prerequisite.
      20O: Commencing once parity is confirmed.

      ## COMMUNICATION
      - Identity: 20O / Operator 20O / kushira
      - Cluster: nishir (large fleet cluster)
      - A2A: enabled
      - Peers: ashira, fushi, manash, minish, nalsha, nemishi, sashina, automata, nixtar, telsha, ishtar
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
