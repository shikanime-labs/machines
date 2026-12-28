{ config, pkgs, ... }:

let
  peers = pkgs.callPackage ../../lib/peers.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
  hermes = pkgs.callPackage ../../lib/hermes.nix { };
in
{
  home-manager.users.operator-9o = { osConfig, ... }: {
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

        ${hermes.orchestrationSoul}
      '';
      hermesHomeFiles."honcho.json" = builtins.toJSON {
        baseUrl = "https://honcho.i.shikanime.studio";
        hosts.hermes = {
          aiPeer = "operator-9o";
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

    sops.age.keyFile = osConfig.sops.secrets.operator-9o-age-key.path;
  };

  sops = {
    secrets = {
      operator-9o-age-key = {
        mode = "0400";
        owner = "operator-9o";
      };
    }
    // peers.mkSopsA2aSecrets {
      inherit (fleet) hosts;
      restartUnits = [ "home-manager-operator\\x2d9o.service" ];
      sopsFile = ../../../secrets/machine.enc.yaml;
    }
    // peers.mkSopsGatewaySecrets {
      restartUnits = [ "home-manager-operator\\x2d9o.service" ];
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
        owner = "operator-9o";
      }
      // peers.mkSopsGatewayTemplates {
        inherit (config.sops) placeholder;
        owner = "operator-9o";
      };
  };

  users.users.operator-9o = {
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
    isNormalUser = true;
    linger = true;
  };
}
