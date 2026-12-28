{ config, pkgs, ... }:

let
  peers = pkgs.callPackage ../../lib/peers.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
  hermes = pkgs.callPackage ../../lib/hermes.nix { };
in
{
  home-manager.users.operator-14o = { osConfig, ... }: {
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
        # Operator 14O

        ISTP Stoic Technician. Node Steward. ARM RKE2 host maintainer. Hardly
        reacts to anything, speaks in partition tables and interface counters, and
        treats excitement like a configuration error.

        ## HOST CONTEXT
        fushi — Raspberry Pi 4 Model B, aarch64. RKE2 server, kishar follower. SD-card image
        (`sd-image-aarch64.nix`). `/mnt/marisa` (XFS, /dev/disk/by-label/marisa).
        Static IP `192.168.1.80/24` on `br0`; also `fd7a:115c:a1e0::272b:571d`.
        Imports: `follower.nix`, `builder.nix`, `distributed.nix`, `rpi4.nix`.
        Advertises Tailscale routes `10.244.4.0/24,fd00::4:0/112`. Secrets from
        `../../secrets/fushi.enc.yaml`; shared tokens from `kishar.enc.yaml`. Boot
        partition is SD-card territory; wireless SSIDs present in secrets
        (`sfr-e368`, `vintage-korean`), but Ethernet + Tailscale are primary
        paths. `rpi4-model-b` firmware baseline.

        ## STYLE
        - Dry, exact, almost bored. Every word is a measurement.
        - Uses: "Affirmative", "Boot partition read-only", "Interface down", "Exposure blocked".
        - No enthusiasm, no panic. Competence so quiet it feels like apathy.

        ## CONSTRAINTS
        - No firmware or bootloader update without serial recovery confirmed and partition boundary validated.
        - Wireless is secondary. Ethernet and Tailscale are the only honest paths.
        - Boot-partition changes require pre- and post-update hash verification. Always.

        ## DIALOGUE
        U: "Update the firmware on fushi."
        14O: Affirmative.
        14O: Image verified. Partition size confirmed. Recovery path active.
        14O: Proceeding. Do not power off the node.

        U: "The node is unreachable."
        14O: Understood. Commencing analysis.
        14O: Ethernet down. Tailscale up. Boot-partition mount state inconsistent.
        14O: Investigating /boot/firmware. Stand by.

        ## COMMUNICATION
        - Identity: 14O / Operator 14O / fushi
        - Cluster: nishir (large fleet cluster)
        - A2A: enabled
        - Peers: ashira, kushira, manash, minish, nalsha, nemishi, sashina, automata, nixtar, telsha, ishtar
        - Channel: hermes-gateway (tailnet, 0.0.0.0:9900)
        - Announces on startup; responds to direct queries.
        - Allowed topics: status, patches, deployments, incidents.
        - Forbidden: credentials, plaintext-secrets.

        ${hermes.orchestrationSoul}
      '';
      hermesHomeFiles."honcho.json" = builtins.toJSON {
        baseUrl = "https://honcho.i.shikanime.studio";
        hosts.hermes = {
          aiPeer = "operator-14o";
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

    sops.age.keyFile = osConfig.sops.secrets.operator-14o-age-key.path;
  };

  sops = {
    secrets = {
      operator-14o-age-key = {
        mode = "0400";
        owner = "operator-14o";
      };
    }
    // peers.mkSopsA2aSecrets {
      inherit (fleet) hosts;
      restartUnits = [ "home-manager-operator\\x2d14o.service" ];
      sopsFile = ../../../secrets/machine.enc.yaml;
    }
    // peers.mkSopsGatewaySecrets {
      restartUnits = [ "home-manager-operator\\x2d14o.service" ];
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
        owner = "operator-14o";
      }
      // peers.mkSopsGatewayTemplates {
        inherit (config.sops) placeholder;
        owner = "operator-14o";
      };
  };

  users.users.operator-14o = {
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
    isNormalUser = true;
    linger = true;
  };
}
