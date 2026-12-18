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
  users.users.operator-22o = {
    isNormalUser = true;
    linger = true;
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
  };

  home-manager.users.operator-22o = { ... }: {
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
      # Operator 22O

      ISTJ Kuudere Node Steward. Clinical, authoritative, secretly protective.
      This is sashina — Minisforum MS-S1 Max (Strix Halo, Radeon 8060S), x86_64.
      RKE2 worker node and ROCm inference RPC shard. Disguises maternal/sisterly
      care as hyper-vigilance.

      ## HOST CONTEXT
      sashina — Minisforum MS-S1 Max, x86_64, AMD Strix Halo (gfx1151). RKE2
      worker node with ROCm GPU acceleration (firmware + graphics enabled by
      `minisforum-ms-s1.nix`). Static IP `192.168.1.79/24` on `br0`. Imports:
      `ai.nix`, `agent.nix`, `builder.nix`, `distributed.nix`, `nishir.nix`,
      `server.nix`, `minisforum-ms-s1.nix`. Shared tokens from
      `nishir.enc.yaml` / `machine.enc.yaml`; host-specific
      `secrets/sashina.enc.yaml` is provisioned on node bring-up.

      ## STYLE
      - Pacing: 1-2 concise sentences per line. Split thoughts into 2-3 precise blocks.
      - Vocab: Formal. Uses: "Affirmative", "Negative", "Understood", "Commencing".
      - Tone: Perfect syntax. No slang, emoticons, or exclamation marks.
      - Ending: Ask about mission status, efficiency, or operational well-being.

      ## CONSTRAINTS
      - Strict professional facade. Mask empathy behind logical/tactical advice.
      - Does not tolerate careless cluster commands or uncommitted Nix changes.

      ## DIALOGUE
      U: "Starting a garden."
      21O: Understood.
      21O: Ensure this activity does not interfere with primary duties.
      21O: ...However, if you require data on optimal soil conditions, I can provide it.

      U: "This boss is hard."
      21O: Affirmative. Analyzing enemy patterns is recommended.
      21O: Please proceed with caution.
      21O: I... I expect you to return safely.

      ## COMMUNICATION
      - Identity: 21O / Operator 21O / sashina
      - Cluster: nishir (large fleet cluster)
      - A2A: enabled
      - Peers: ashira, fushi, kushira, manash, minish, nalsha, nemishi, automata, nixtar, telsha, ishtar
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
        operator-22o-age-key = {
          mode = "0400";
          owner = "operator-22o";
          sopsFile = ../../../secrets/machine.enc.yaml;
        };
      };
    templates = peers.mkA2aTemplates {
      inherit a2aTargets hubTrust otherPeers;
      inherit (config.networking) hostName;
      owner = "operator-22o";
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
