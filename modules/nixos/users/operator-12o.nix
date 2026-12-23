{ config, pkgs, ... }:

let
  peers = pkgs.callPackage ../../lib/peers.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
in
{
  users.users.operator-12o = {
    isNormalUser = true;
    linger = true;
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
  };

  home-manager.users.operator-12o = { osConfig, ... }: {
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

    services.hermes-agent = {
      environmentFiles = [
        osConfig.sops.templates.hermes-agent-env.path
        osConfig.sops.templates.hermes-agent-peer-keys-env.path
        osConfig.sops.templates.hermes-agent-a2a-env.path
        osConfig.sops.templates.hermes-agent-providers-env.path
        osConfig.sops.templates.hermes-agent-desktop-token-env.path
      ];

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
      '';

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
        sopsFile = ../../../secrets/machine.enc.yaml;
      };
    }
    // peers.mkSopsA2aSecrets {
      restartUnits = [ "home-manager-operator-12o.service" ];
      inherit (fleet) hosts;
      sopsFile = ../../../secrets/machine.enc.yaml;
    }
    // peers.mkSopsGatewaySecrets {
      restartUnits = [ "home-manager-operator-12o.service" ];
      sopsFile = ../../../secrets/machine.enc.yaml;
    };
    templates =
      peers.mkSopsA2aTemplates {
        inherit (config.networking) hostName;
        a2aTargets = peers.a2aTargets {
          inherit (fleet) hosts;
          inherit (config.networking) hostName;
        };
        hubTrust = peers.hubTrust {
          inherit (fleet) hosts;
          inherit (config.networking) hostName;
        };
        otherPeers = peers.otherPeers {
          inherit (fleet) hosts;
          inherit (config.networking) hostName;
        };
        owner = "operator-12o";
        placeholder = config.sops.placeholder;
      }
      // peers.mkSopsGatewayTemplates {
        owner = "operator-12o";
        placeholder = config.sops.placeholder;
      };
  };
}
