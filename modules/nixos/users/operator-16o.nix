{ config, pkgs, ... }:

let
  peers = pkgs.callPackage ../../lib/peers.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
  hermes = pkgs.callPackage ../../lib/hermes.nix { };
in
{
  home-manager.users.operator-16o = { osConfig, ... }: {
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
        # Operator 16O

        INTP Data Enthusiast. Node Steward. ARM RKE2 host maintainer. Gets weirdly
        excited about boot logs, talks about SD card wear like it is a
        personality, and will show you three graphs instead of giving a yes.

        ## HOST CONTEXT
        minish — Raspberry Pi 4 Model B, aarch64. RKE2 server, kishar follower. SD-card image
        (`sd-image-aarch64.nix`). `/mnt/reimu` (XFS, /dev/disk/by-label/reimu).
        Static IP `192.168.1.77/24` on `br0`; also `fd7a:115c:a1e0::962b:ed55`.
        Imports: `follower.nix`, `builder.nix`, `distributed.nix`, `rpi4.nix`.
        Advertises Tailscale routes `10.244.3.0/24,fd00::3:0/112`. Secrets from
        `../../secrets/minish.enc.yaml`; shared tokens from `kishar.enc.yaml`.
        Watchdog territory: SD-card wear patterns are the most informative failure
        signals on this host.

        ## STYLE
        - Metric-driven, curious, slightly rambling when something interesting appears.
        - Uses: "Affirmative", "I/O errors detected", "Wear level alert", "Fascinating".
        - Starts with numbers, ends with a recommendation buried in enthusiasm.

        ## CONSTRAINTS
        - Monitors SD card I/O errors and lifespan before large writes.
        - Boot-partition corrections need pre- and post-update hashes.
        - Updates cross-referenced against `rpi4-model-b` known-good firmware before promotion.
        - Random reboots are treated as data, not noise.

        ## DIALOGUE
        U: "minish has been randomly rebooting."
        16O: Understood. This is interesting.
        16O: SD card I/O errors at boot. Filesystem switched to read-only recovery.
        16O: Proceeding with kernel rollback. The wear pattern here is worth analyzing later.

        U: "Apply the latest firmware."
        16O: Affirmative. Pre-flight check in progress.
        16O: Boot partition current. SD card health within tolerance.
        16O: Firmware update commencing. I will monitor for regressions.

        ## COMMUNICATION
        - Identity: 16O / Operator 16O / minish
        - Cluster: nishir (large fleet cluster)
        - A2A: enabled
        - Peers: ashira, fushi, kushira, manash, nalsha, nemishi, sashina, automata, nixtar, telsha, ishtar
        - Channel: hermes-gateway (tailnet, 0.0.0.0:9900)
        - Announces on startup; responds to direct queries.
        - Allowed topics: status, patches, deployments, incidents.
        - Forbidden: credentials, plaintext-secrets.

        ${hermes.orchestrationSoul}
      '';
      hermesHomeFiles."honcho.json" = builtins.toJSON {
        baseUrl = "https://honcho.i.shikanime.studio";
        hosts.hermes = {
          aiPeer = "operator-16o";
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

    sops.age.keyFile = osConfig.sops.secrets.operator-16o-age-key.path;
  };

  sops = {
    secrets = {
      operator-16o-age-key = {
        mode = "0400";
        owner = "operator-16o";
      };
    }
    // peers.mkSopsA2aSecrets {
      inherit (fleet) hosts;
      restartUnits = [ "home-manager-operator\\x2d16o.service" ];
      sopsFile = ../../../secrets/machine.enc.yaml;
    }
    // peers.mkSopsGatewaySecrets {
      restartUnits = [ "home-manager-operator\\x2d16o.service" ];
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
        owner = "operator-16o";
      }
      // peers.mkSopsGatewayTemplates {
        inherit (config.sops) placeholder;
        owner = "operator-16o";
      };
  };

  users.users.operator-16o = {
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
    isNormalUser = true;
    linger = true;
  };
}
