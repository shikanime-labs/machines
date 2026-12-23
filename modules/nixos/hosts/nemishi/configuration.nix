{ modulesPath, ... }:

{
  imports = [
    ../../../../modules/nixos/profiles/leader.nix
    ../../../../modules/nixos/profiles/kishar.nix
    ../../../../modules/nixos/hardware/rpi5.nix
    "${modulesPath}/installer/sd-card/sd-image-aarch64.nix"
    ../../../../modules/nixos/users/operator-18o.nix
  ];

  boot.zfs.forceImportRoot = false;

  disko.devices.disk.data = {
    content = {
      format = "xfs";
      mountOptions = [
        "nofail"
        "x-systemd.device-timeout=10s"
        "x-systemd.mount-timeout=30s"
      ];
      mountpoint = "/mnt/data";
      type = "filesystem";
    };
    device = "/dev/nvme0n1";
    type = "disk";
  };

  environment.persistence."/mnt/data" = {
    directories = [
      "/etc/cni/net.d"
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

  fileSystems."/mnt/data".neededForBoot = true;
  hardware.facter.reportPath = ./facter.json;

  networking = {
    defaultGateway = {
      address = "192.168.1.1";
      interface = "br0";
    };
    hostName = "nemishi";
    interfaces.br0.ipv4.addresses = [
      {
        address = "192.168.1.27";
        prefixLength = 24;
      }
    ];
  };

  nix.settings.build-dir = "/mnt/data/nix/builds";

  services = {

    knix = {
      labels = {
        "beta.kubernetes.io/instance-type" = "rpi5";
        "node.kubernetes.io/instance-type" = "rpi5";
      };
      nodeIP = "192.168.1.27,fd7a:115c:a1e0::b22b:8042";
    };
  };

  sops = {
    defaultSopsFile = ../../../../secrets/nemishi.enc.yaml;
    defaultSopsFormat = "yaml";

    secrets = {
      flux-age-key.sopsFile = ../../../../secrets/kishar/server.enc.yaml;
      flux-operator-web-client-secret.sopsFile = ../../../../secrets/kishar/server.enc.yaml;
    };
  };
}
