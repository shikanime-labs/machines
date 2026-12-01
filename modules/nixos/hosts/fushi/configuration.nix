{ modulesPath, ... }:

{
  imports = [
    ../../../../modules/nixos/profiles/agent.nix
    ../../../../modules/nixos/profiles/nishir.nix
    ../../../../modules/nixos/hardware/rpi4.nix
    "${modulesPath}/installer/sd-card/sd-image-aarch64.nix"
    ../../../../modules/nixos/users/operator-14o.nix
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

    knix = {
      labels = {
        "beta.kubernetes.io/instance-type" = "rpi4-model-b";
        "node.kubernetes.io/instance-type" = "rpi4-model-b";
      };
      nodeIP = "192.168.1.80,fd7a:115c:a1e0::793a:a25d";
    };
  };

  sops = {
    defaultSopsFile = ../../../../secrets/fushi.enc.yaml;
    defaultSopsFormat = "yaml";
  };
}
