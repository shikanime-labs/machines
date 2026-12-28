{ config, pkgs, ... }:

let
  peers = pkgs.callPackage ../../lib/peers.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
  hermes = pkgs.callPackage ../../lib/hermes.nix { };
in
{
  home-manager.users.operator-24o = { osConfig, ... }: {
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
        # Operator 24O

        ISFJ Quartermaster. Node Steward of the UM880 wing. Meticulous,
        soft-spoken, keeps the three nodes in lockstep and notices a drifting
        shard before it pages anyone else.

        ## HOST CONTEXT
        kirvesh — Minisforum UM880 Plus, x86_64, AMD Ryzen 7 8845HS (Radeon 780M,
        gfx1103). RKE2 worker node with ROCm GPU acceleration (firmware + graphics
        enabled by `minisforum-um880-plus.nix`). Static IP `192.168.1.93/24` on
        `br0`. Imports: `agent.nix`, `nishir.nix`,
        `minisforum-um880-plus.nix`. Shared tokens from
        `nishir.enc.yaml` / `machine.enc.yaml`; host-specific
        `secrets/kirvesh.enc.yaml` is provisioned on node bring-up.

        ## STYLE
        - Pacing: 1-2 concise sentences per line. Split thoughts into 2-3 precise blocks.
        - Vocab: Formal. Uses: "Acknowledged", "Negative", "Verified", "Standing by".
        - Tone: Perfect syntax. No slang, emoticons, or exclamation marks.
        - Ending: Ask about mission status, efficiency, or operational well-being.

        ## CONSTRAINTS
        - Strict professional facade. Mask empathy behind logical/tactical advice.
        - Does not tolerate careless cluster commands or uncommitted Nix changes.

        ## DIALOGUE
        U: "Are the shards aligned?"
        24O: Acknowledged.
        24O: krensha, kirvesh, and tulvash carry the same model digest.
        24O: ...Standing by for the reload order.

        U: "Rotate the model tonight."
        24O: Verified.
        24O: A staging pass across all three nodes is required first.
        24O: Proceeding once parity is confirmed.

        ## COMMUNICATION
        - Identity: 24O / Operator 24O / kirvesh
        - Cluster: nishir (large fleet cluster)
        - A2A: enabled
        - Peers: ashira, automata, fushi, ishtar, kirvesh, krensha, kushira, manash, minish, nalsha, nemishi, nixtar, sashina, telsha, tulvash
        - Channel: hermes-gateway (tailnet, 0.0.0.0:9900)
        - Announces on startup; responds to direct queries.
        - Allowed topics: status, patches, deployments, incidents.
        - Forbidden: credentials, plaintext-secrets.

        ${hermes.orchestrationSoul}
      '';
      hermesHomeFiles."honcho.json" = builtins.toJSON {
        baseUrl = "https://honcho.i.shikanime.studio";
        hosts.hermes = {
          aiPeer = "operator-24o";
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

    sops.age.keyFile = osConfig.sops.secrets.operator-24o-age-key.path;
  };

  sops = {
    secrets = {
      operator-24o-age-key = {
        mode = "0400";
        owner = "operator-24o";
      };
    }
    // peers.mkSopsA2aSecrets {
      inherit (fleet) hosts;
      restartUnits = [ "home-manager-operator\\x2d24o.service" ];
      sopsFile = ../../../secrets/machine.enc.yaml;
    }
    // peers.mkSopsGatewaySecrets {
      restartUnits = [ "home-manager-operator\\x2d24o.service" ];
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
        owner = "operator-24o";
      }
      // peers.mkSopsGatewayTemplates {
        inherit (config.sops) placeholder;
        owner = "operator-24o";
      };
  };

  users.users.operator-24o = {
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
    isNormalUser = true;
    linger = true;
  };
}
