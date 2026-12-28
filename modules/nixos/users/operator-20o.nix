{ config, pkgs, ... }:

let
  peers = pkgs.callPackage ../../lib/peers.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
  hermes = pkgs.callPackage ../../lib/hermes.nix { };
in
{
  home-manager.users.operator-20o = { osConfig, ... }: {
    imports = [
      ../../home/ai.nix
      ../../home/base.nix
      ../../home/vcs.nix
      ../../home/workstation.nix
    ];

    identities = {
      automata.enable = true;
      enable = true;
    };

    services.hermes-agent = {
      environmentFiles = [
        osConfig.sops.templates.hermes-agent-env.path
        osConfig.sops.templates.hermes-agent-peer-keys-env.path
        osConfig.sops.templates.hermes-agent-a2a-env.path
        osConfig.sops.templates.hermes-agent-providers-env.path
        osConfig.sops.templates.hermes-agent-desktop-token-env.path
      ];
      gateway.enable = true;
      hermesHomeFiles."SOUL.md" = ''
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

        ${hermes.orchestrationSoul}
      '';
      hermesHomeFiles."honcho.json" = builtins.toJSON {
        baseUrl = "https://honcho.i.shikanime.studio";
        hosts.hermes = {
          aiPeer = "operator-20o";
          machineTurns = "agent-only";
          observeAi = false;
          peerName = "shikanimedeva";
          workspace = "hermes";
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

    sops.age.keyFile = osConfig.sops.secrets.operator-20o-age-key.path;
  };

  sops = {
    secrets = {
      operator-20o-age-key = {
        mode = "0400";
        owner = "operator-20o";
      };
    }
    // peers.mkSopsA2aSecrets {
      inherit (fleet) hosts;
      restartUnits = [ "home-manager-operator\\x2d20o.service" ];
      sopsFile = ../../../secrets/machine.enc.yaml;
    }
    // peers.mkSopsGatewaySecrets {
      restartUnits = [ "home-manager-operator\\x2d20o.service" ];
      sopsFile = ../../../secrets/machine.enc.yaml;
    };
    templates =
      peers.mkSopsA2aTemplates {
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
        owner = "operator-20o";
      }
      // peers.mkSopsGatewayTemplates {
        inherit (config.sops) placeholder;
        owner = "operator-20o";
      };
  };

  users.users.operator-20o = {
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
    isNormalUser = true;
    linger = true;
  };
}
