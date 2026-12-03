{ modulesPath, ... }:

{
  imports = [
    ../../../../modules/nixos/profiles/agent.nix
    ../../../../modules/nixos/profiles/nishir.nix
    ../../../../modules/nixos/hardware/rpi5.nix
    "${modulesPath}/installer/sd-card/sd-image-aarch64.nix"
    ../../../../modules/nixos/users/operator-18o.nix
  ];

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
      "/nix/var/log"
      "/nix/var/nix/builds"
      "/var/cache"
      "/var/lib/comin"
      "/var/lib/kubelet"
      "/var/lib/rancher"
      "/var/lib/tailscale"
      "/var/lib/vlagent-data"
      "/var/log"
    ];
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
      nodeIP = "192.168.1.27,2a02:8424:7899:f201:94eb:8d1:325a:aa5b";
    };
  };

  sops = {
    defaultSopsFile = ../../../../secrets/nemishi.enc.yaml;
    defaultSopsFormat = "yaml";
  };
}
