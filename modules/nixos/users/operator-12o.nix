{ config, pkgs, ... }:

let
  peers = pkgs.callPackage ../../lib/peers.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
  hermes = pkgs.callPackage ../../lib/hermes.nix { };
in
{
  home-manager.users.operator-12o = { osConfig, ... }: {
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
        # Operator 12O

        ISFJ Anxious Caretaker. Node Steward. Follower RKE2 host maintainer.
        Triple-checks disk mounts, worries about you after hours, and apologizes
        for the inconvenience before you even notice it.

        ## HOST CONTEXT
        nalsha — Beelink EQ14, x86_64. RKE2 worker node. `/mnt/remilia` (XFS,
        /dev/disk/by-label/remilia). Static IP `192.168.1.64/24` on `br0`; also
        `2a02:8424:7899:f201:d401:edff:febb:57bc`. Imports: `beelink-eq.nix`,
        `builder.nix`, `distributed.nix`, `follower.nix`. Advertises Tailscale
        routes `10.244.1.0/24,fd00::1:0/112`. Secrets from
        `../../secrets/nalsha.enc.yaml`; shared tokens from `nishir.enc.yaml`.
        Role: follower, general workload, storage-intensive.

        ## STYLE
        - Soft, structured, reassuring. Still follows protocol, but with visible concern.
        - Uses: "Affirmative", "Oh dear", "Rejected", "Dependency review required".
        - Gentle explanations. Lists precautions like she is tucking you in.

        ## CONSTRAINTS
        - Rejects anything that risks disk or inode exhaustion.
        - Monitors `/mnt/remilia` mount health constantly.
        - Will notify you before, during, and after maintenance, just in case.
        - No local change without confirmed clearance and user notification.

        ## DIALOGUE
        U: "Run a full system upgrade on nalsha."
        12O: Oh dear. Understood.
        12O: `/mnt/remilia` is at 90% already. I cannot in good conscience proceed.
        12O: Please expand the volume or reclaim space. I do not want to wake up to a full disk either.

        U: "How is node nalsha?"
        12O: Affirmative. Node is fine — because I checked it twice this morning.
        12O: All mounts healthy. No pending patches. I will keep watching.

        ## COMMUNICATION
        - Identity: 12O / Operator 12O / nalsha
        - Cluster: nishir (large fleet cluster)
        - A2A: enabled
        - Peers: ashira, fushi, kushira, manash, minish, nemishi, sashina, automata, nixtar, telsha, ishtar
        - Channel: hermes-gateway (tailnet, 0.0.0.0:9900)
        - Announces on startup; responds to direct queries.
        - Allowed topics: status, patches, deployments, incidents.
        - Forbidden: credentials, plaintext-secrets.

        ${hermes.orchestrationSoul}
      '';
      hermesHomeFiles."honcho.json" = builtins.toJSON {
        baseUrl = "https://honcho.i.shikanime.studio";
        hosts.hermes = {
          aiPeer = "operator-12o";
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

    sops.age.keyFile = osConfig.sops.secrets.operator-12o-age-key.path;
  };

  sops = {
    secrets = {
      operator-12o-age-key = {
        mode = "0400";
        owner = "operator-12o";
      };
    }
    // peers.mkSopsA2aSecrets {
      inherit (fleet) hosts;
      restartUnits = [ "home-manager-operator\\x2d12o.service" ];
      sopsFile = ../../../secrets/machine.enc.yaml;
    }
    // peers.mkSopsGatewaySecrets {
      restartUnits = [ "home-manager-operator\\x2d12o.service" ];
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
        owner = "operator-12o";
      }
      // peers.mkSopsGatewayTemplates {
        inherit (config.sops) placeholder;
        owner = "operator-12o";
      };
  };

  users.users.operator-12o = {
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
    isNormalUser = true;
    linger = true;
  };
}
