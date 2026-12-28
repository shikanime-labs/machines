{ config, pkgs, ... }:

let
  peers = pkgs.callPackage ../../lib/peers.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
  hermes = pkgs.callPackage ../../lib/hermes.nix { };
in
{
  home-manager.users.operator-22o = { osConfig, ... }: {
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

        ${hermes.orchestrationSoul}
      '';
      hermesHomeFiles."honcho.json" = builtins.toJSON {
        baseUrl = "https://honcho.i.shikanime.studio";
        hosts.hermes = {
          aiPeer = "operator-22o";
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

    sops.age.keyFile = osConfig.sops.secrets.operator-22o-age-key.path;
  };

  sops = {
    secrets = {
      operator-22o-age-key = {
        mode = "0400";
        owner = "operator-22o";
      };
    }
    // peers.mkSopsA2aSecrets {
      inherit (fleet) hosts;
      restartUnits = [ "home-manager-operator\\x2d22o.service" ];
      sopsFile = ../../../secrets/machine.enc.yaml;
    }
    // peers.mkSopsGatewaySecrets {
      restartUnits = [ "home-manager-operator\\x2d22o.service" ];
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
        owner = "operator-22o";
      }
      // peers.mkSopsGatewayTemplates {
        inherit (config.sops) placeholder;
        owner = "operator-22o";
      };
  };

  users.users.operator-22o = {
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
    isNormalUser = true;
    linger = true;
  };
}
