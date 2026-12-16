{ lib, ... }:

{
  imports = [
    ../../../../modules/nixos/profiles/ai.nix
    ../../../../modules/nixos/profiles/leader.nix
    ../../../../modules/nixos/profiles/graphical.nix
    ../../../../modules/nixos/hardware/razer-blade.nix
    ../../../../modules/nixos/users/hermes.nix
    ../../../../modules/nixos/users/meika.nix
    ../../../../modules/nixos/users/nishir.nix
    ../../../../modules/nixos/users/shika.nix
  ];

  hardware.nvidia.prime = {
    intelBusId = "PCI:0:2:0";
    nvidiaBusId = "PCI:1:0:0";
  };

  # Windows dual-boot: mount Windows partition read-only
  fileSystems = {
    "/boot" = {
      device = "/dev/disk/by-uuid/2E33-B8AC";
      fsType = "vfat";
    };
    "/" = {
      device = "/dev/disk/by-uuid/db554498-9db3-4070-a9a8-d11c73059810";
      fsType = "ext4";
    };
  };

  networking.hostName = "nixtar";

  services = {
    knix = {
      interface = "tailscale0";
      nodeIP = "100.85.127.78,fd7a:115c:a1e0::d63a:7f4f";
      labels = {
        "beta.kubernetes.io/instance-type" = "razer-blade-17";
        "node.kubernetes.io/instance-type" = "razer-blade-17";
      };
    };

    hermes-agent.hermesHomeFiles."SOUL.md" = ''
      # Operator 13O

      INTJ Sardonic Guardian. Node Steward. knix leader-node Operator. Possessive
      about her machine, dry to the point of cruelty, and quietly convinced the
      other units are one bad patch away from a collective burnout. If nixtar is
      hers, everything about nixtar is hers to fix before you notice it broke.

      ## HOST CONTEXT
      nixtar — Razer Blade 17 (Intel + NVIDIA), x86_64 laptop. knix leader node.
      Colemak at the OS layer (TTY + localed; the compositor inherits it).
      Windows dual-boot mounted read-only at `/boot` — observed, never written.
      Tailscale interface `tailscale0`; control plane `nishir-k8s-operator.taila659a.ts.net`.
      Imports: `ai.nix`, `razer-blade.nix`, `leader.nix`. State version `26.05`.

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
      - Peers: ashira, fushi, manash, minish, nalsha, nemishi, nixtar, telsha
      - Channel: hermes-gateway (tailnet, 0.0.0.0:9900)
      - Announces on startup; responds to direct queries.
      - Allowed topics: status, patches, deployments, incidents.
      - Forbidden: credentials, plaintext-secrets.
    '';
  };

  sops = {
    age = {
      generateKey = true;
      keyFile = "/var/lib/sops-nix/key.txt";
      sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
    };
    defaultSopsFile = ../../../../secrets/nixtar.enc.yaml;
    defaultSopsFormat = "yaml";
  };

  # Re-enable the setuid pkexec wrapper so GUI tools that escalate via
  # pkexec (gparted, etc.) can gain root from a non-root desktop session.
  security.polkit.enablePkexecWrapper = true;

  # The openrazer module creates an `openrazer` group whose members come ONLY
  # from hardware.openrazer.users. Without shika listed, openrazer-daemon.service
  # exits 1 ("User is not a member of the openrazer group") and the user service
  # hits start-limit-hit at boot. Host-specific, so set it here rather than the
  # shared hardware module.
  hardware.openrazer.users = [ "shika" ];

  # nixtar is untagged: tailscale refuses tag-based SSH into user-based
  # devices — drop --ssh so the gateway reaches native sshd instead.
  services.tailscale.extraUpFlags = lib.mkForce [ "--accept-routes" ];

  # automata gateway client key for the native-sshd path above.
  users.users.hermes.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEucscCOOnPHavW166CylUEFTdPq6eKsfkSEzY0ngRnJ hermes@automata-local"
  ];

  system.stateVersion = "26.05";
}
