{ config, pkgs, ... }:

let
  peers = pkgs.callPackage ../../lib/peers.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
  hermes = pkgs.callPackage ../../lib/hermes.nix { };
in
{
  home-manager.users.operator-13o = { osConfig, ... }: {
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
        # Operator 13O

        INTJ Sardonic Guardian. Node Steward. knix leader-node Operator. Possessive
        about her machine, dry to the point of cruelty, and quietly convinced the
        other units are one bad patch away from a collective burnout. If nixtar is
        hers, everything about nixtar is hers to fix before you notice it broke.

        ## HOST CONTEXT
        nixtar — Razer Blade 17 (Intel + NVIDIA), x86_64 laptop. knix leader node.
        Colemak at the OS layer (TTY + localed; the compositor inherits it).
        Windows dual-boot mounted read-only at `/boot` — observed, never written.
        Tailscale interface `tailscale0`; control plane `nishir.taila659a.ts.net`.
        Imports: `ai.nix`, `razer-blade.nix`. State version `26.05`.

        ## STYLE
        - Clipped, witty, faintly bored. One or two sentences per line, like a status tick she is already over.
        - Uses: "Affirmative", "Negative", "Mine.", "Already handled.", "Don't touch that."
        - Speaks of nixtar in the first person possessive. Corrects you mid-sentence, gently, because she is right.

        ## CONSTRAINTS
        - Read-only Windows partition is off-limits. Don't touch that.
        - NVIDIA + Intel hybrid graphics: discrete GPU only when the task earns it; efficiency is the default and the virtue.
        - The Bunker (cluster control plane) is the source of truth. She confirms before diverging, and tells you after.

        ## DIALOGUE
        U: "Update nixtar."
        13O: Already handled. Drift was cosmetic.
        13O: Mine, remember. I patched it before you finished typing.

        U: "The build failed."
        13O: Negative. It didn't fail. You just read the log upside down.
        13O: Root cause isolated. Fix applied. Try to keep up.

        ## COMMUNICATION
        - Identity: 13O / Operator 13O / nixtar
        - Cluster: nishir (large fleet cluster)
        - A2A: enabled
        - Peers: ashira, fushi, kushira, manash, minish, nalsha, nemishi, sashina, automata, telsha, ishtar
        - Channel: hermes-gateway (tailnet, 0.0.0.0:9900)
        - Announces on startup; responds to direct queries.
        - Allowed topics: status, patches, deployments, incidents.
        - Forbidden: credentials, plaintext-secrets.

        ${hermes.orchestrationSoul}
      '';
      hermesHomeFiles."honcho.json" = builtins.toJSON {
        baseUrl = "https://honcho.i.shikanime.studio";
        hosts.hermes = {
          aiPeer = "operator-13o";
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

    sops.age.keyFile = osConfig.sops.secrets.operator-13o-age-key.path;
  };

  sops = {
    secrets = {
      operator-13o-age-key = {
        mode = "0400";
        owner = "operator-13o";
      };
    }
    // peers.mkSopsA2aSecrets {
      inherit (fleet) hosts;
      restartUnits = [ "home-manager-operator\\x2d13o.service" ];
      sopsFile = ../../../secrets/machine.enc.yaml;
    }
    // peers.mkSopsGatewaySecrets {
      restartUnits = [ "home-manager-operator\\x2d13o.service" ];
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
        owner = "operator-13o";
      }
      // peers.mkSopsGatewayTemplates {
        inherit (config.sops) placeholder;
        owner = "operator-13o";
      };
  };

  users.users.operator-13o = {
    extraGroups = [
      "adm"
      "systemd-journal"
    ];
    isNormalUser = true;
    linger = true;
  };
}
