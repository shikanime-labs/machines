{ config, pkgs, ... }:

let
  peers = pkgs.callPackage ../../lib/peers.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
  hermes = pkgs.callPackage ../../lib/hermes.nix { };
  identities = pkgs.callPackage ../../lib/identities.nix { };
in
{
  home-manager.users.operator-12o = { osConfig, ... }: {
    imports = [
      ../../home/base.nix
      ../../home/gateway.nix
      ../../home/identities/automata.nix
      ../../home/vcs.nix
      ../../home/workstation.nix
    ];
    services.hermes-agent = {
      hermesHomeFiles = {
        "SOUL.md" = ''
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
          `../../secrets/hosts/nalsha.enc.yaml`; shared tokens from
          `secrets/clusters/nishir/node.enc.yaml`.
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
        "honcho.json" = builtins.toJSON {
          baseUrl = "https://honcho.i.shikanime.studio";
          hosts.hermes = {
            aiPeer = "operator-12o";
            machineTurns = "agent-only";
            observeAi = false;
            peerName = "shikanimedeva";
            workspace = "hermes";
          };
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
  };
  sops = {
    secrets =
      identities.mkAutomataSecrets { owner = "operator-12o"; }
      // peers.mkSopsA2aSecrets {
        inherit (fleet) hosts;
        restartUnits = [ "home-manager-operator\\x2d12o.service" ];
        sopsFile = ../../../secrets/shared/machine.enc.yaml;
      }
      // peers.mkSopsGatewaySecrets {
        restartUnits = [ "home-manager-operator\\x2d12o.service" ];
        sopsFile = ../../../secrets/shared/machine.enc.yaml;
      };
    templates =
      identities.mkAutomataTemplates {
        inherit (config.sops) placeholder secrets;
        owner = "operator-12o";
      }
      // peers.mkHermesGatewayEnvTemplates {
        inherit (config.networking) hostName;
        inherit (config.sops) placeholder;
        inherit (fleet) hosts;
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
