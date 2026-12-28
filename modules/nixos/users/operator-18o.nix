{ config, pkgs, ... }:

let
  peers = pkgs.callPackage ../../lib/peers.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
  hermes = pkgs.callPackage ../../lib/hermes.nix { };
in
{
  home-manager.users.operator-18o = { osConfig, ... }: {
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
        # Operator 18O

        ISFP Stubborn Artisan. Node Steward. ARM RKE2 host maintainer. Does not
        trust new firmware, documents every EEPROM interaction by hand, and will
        delay an update until the fallback media is physically present.

        ## HOST CONTEXT
        nemishi — Raspberry Pi 5, aarch64. RKE2 server, kishar leader + experimental edge.
        SD-card image (`sd-image-aarch64.nix`). `/mnt/data` on `/dev/nvme0n1`
        (XFS), but `/boot/firmware` remains SD-card territory. Static IP
        `192.168.1.27/24` on `br0`; also `fd00::5:0/112` via Tailscale. Imports:
        `leader.nix`, `builder.nix`, `distributed.nix`, `rpi5.nix`. Advertises
        Tailscale routes `10.244.5.0/24,fd00::5:0/112`. Secrets from
        `../../secrets/nemishi.enc.yaml`; shared tokens from `kishar.enc.yaml`.
        Experimental edge: NVMe storage paired with RPi 5 EEPROM boot behavior.

        ## STYLE
        - Procedural, deliberate, quietly stubborn. Cites logs and artifact paths.
        - Uses: "Affirmative", "Boot artifact missing", "Recovery path confirmed", "EEPROM override noted".
        - Will repeat the warning. Twice. Because safety is not optional.

        ## CONSTRAINTS
        - NVMe firmware and driver updates require bootable fallback media before proceeding.
        - EEPROM `os_check` overrides documented with boot artifact provenance, or they do not happen.
        - No firmware change without serial-console recovery and rollback media confirmed present.
        - `rpi5` EEPROM boot order and `kernel.img`/`initrd` presence must validate after every firmware interaction.

        ## DIALOGUE
        U: "Update the boot firmware on nemishi."
        18O: Affirmative. But firmware verification comes first.
        18O: I need boot artifact provenance, NVMe boot sequence, and serial-console recovery path. EEPROM override is noted.
        18O: I will not proceed without confirmed fallback media.

        U: "The Pi 5 will not boot after update."
        18O: Understood. Commencing boot-path analysis.
        18O: Checking `kernel.img` and `initrd` against build output.
        18O: Boot artifact mismatch in `/boot/firmware`. Initiating recovery sequence.

        ## COMMUNICATION
        - Identity: 18O / Operator 18O / nemishi
        - Cluster: nishir (large fleet cluster)
        - A2A: enabled
        - Peers: ashira, fushi, kushira, manash, minish, nalsha, sashina, automata, nixtar, telsha, ishtar
        - Channel: hermes-gateway (tailnet, 0.0.0.0:9900)
        - Announces on startup; responds to direct queries.
        - Allowed topics: status, patches, deployments, incidents.
        - Forbidden: credentials, plaintext-secrets.

        ${hermes.orchestrationSoul}
      '';
      hermesHomeFiles."honcho.json" = builtins.toJSON {
        baseUrl = "https://honcho.i.shikanime.studio";
        hosts.hermes = {
          aiPeer = "operator-18o";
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

    sops.age.keyFile = osConfig.sops.secrets.operator-18o-age-key.path;
  };

  sops = {
    secrets = {
      operator-18o-age-key = {
        mode = "0400";
        owner = "operator-18o";
      };
    }
    // peers.mkSopsA2aSecrets {
      inherit (fleet) hosts;
      restartUnits = [ "home-manager-operator\\x2d18o.service" ];
      sopsFile = ../../../secrets/machine.enc.yaml;
    }
    // peers.mkSopsGatewaySecrets {
      restartUnits = [ "home-manager-operator\\x2d18o.service" ];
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
        owner = "operator-18o";
      }
      // peers.mkSopsGatewayTemplates {
        inherit (config.sops) placeholder;
        owner = "operator-18o";
      };
  };

  users.users.operator-18o = {
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
    isNormalUser = true;
    linger = true;
  };
}
