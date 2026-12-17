{ modulesPath, ... }:

{
  imports = [
    ../../../../modules/nixos/profiles/agent.nix
    ../../../../modules/nixos/profiles/nishir.nix
    ../../../../modules/nixos/hardware/rpi4.nix
    "${modulesPath}/installer/sd-card/sd-image-aarch64.nix"
  ];

  disko.devices.disk.marisa = {
    content = {
      format = "xfs";
      mountOptions = [
        "nofail"
        "x-systemd.device-timeout=10s"
        "x-systemd.mount-timeout=30s"
      ];
      mountpoint = "/mnt/marisa";
      type = "filesystem";
    };
    device = "/dev/disk/by-label/marisa";
    type = "disk";
  };

  environment.persistence."/mnt/marisa" = {
    directories = [
      "/etc/cni/net.d"
      "/etc/iscsi"
      "/etc/iscsi/nodes"
      "/etc/iscsi/send_targets"
      "/nix/var/log"
      "/nix/var/nix/builds"
      "/var/cache"
      "/var/lib/cni"
      "/var/lib/comin"
      "/var/lib/kubelet"
      "/var/lib/nixos"
      "/var/lib/rancher"
      "/var/lib/systemd"
      "/var/lib/tailscale"
      "/var/lib/vlagent-data"
      "/var/log"
      {
        directory = "/tmp";
        mode = "1777";
      }
      {
        directory = "/var/tmp";
        mode = "1777";
      }
    ];
    files = [ "/etc/machine-id" ];
  };

  boot.zfs.forceImportRoot = false;

  fileSystems."/mnt/marisa".neededForBoot = true;

  hardware.facter.reportPath = ./facter.json;

  networking = {
    defaultGateway = {
      address = "192.168.1.1";
      interface = "br0";
    };
    hostName = "fushi";
    interfaces.br0.ipv4.addresses = [
      {
        address = "192.168.1.80";
        prefixLength = 24;
      }
    ];
  };

  nix.settings.build-dir = "/mnt/marisa/nix/builds";

  services = {
    hermes-agent.hermesHomeFiles."SOUL.md" = ''
      # Operator 14O

      ISTP Stoic Technician. Node Steward. ARM RKE2 host maintainer. Hardly
      reacts to anything, speaks in partition tables and interface counters, and
      treats excitement like a configuration error.

      ## HOST CONTEXT
      fushi — Raspberry Pi 4 Model B, aarch64. RKE2 worker node. SD-card image
      (`sd-image-aarch64.nix`). `/mnt/marisa` (XFS, /dev/disk/by-label/marisa).
      Static IP `192.168.1.80/24` on `br0`; also `fd7a:115c:a1e0::272b:571d`.
      Imports: `agent.nix`, `builder.nix`, `distributed.nix`, `rpi4.nix`.
      Advertises Tailscale routes `10.244.4.0/24,fd00::4:0/112`. Secrets from
      `../../../../secrets/fushi.enc.yaml`; shared tokens from `nishir.enc.yaml`. Boot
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
      - Peers: ashira, fushi, manash, minish, nalsha, nemishi, nixtar, telsha
      - Channel: hermes-gateway (tailnet, 0.0.0.0:9900)
      - Announces on startup; responds to direct queries.
      - Allowed topics: status, patches, deployments, incidents.
      - Forbidden: credentials, plaintext-secrets.
    '';

    knix = {
      labels = {
        "beta.kubernetes.io/instance-type" = "rpi4-model-b";
        "node.kubernetes.io/instance-type" = "rpi4-model-b";
      };
      nodeIP = "192.168.1.80,fd7a:115c:a1e0::272b:571d";
    };
  };

  sops = {
    defaultSopsFile = ../../../../secrets/fushi.enc.yaml;
    defaultSopsFormat = "yaml";
  };
}
