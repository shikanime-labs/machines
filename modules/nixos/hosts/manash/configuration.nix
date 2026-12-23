{
  imports = [
    ../../../../modules/nixos/profiles/leader.nix
    ../../../../modules/nixos/profiles/nishir.nix
    ../../../../modules/nixos/hardware/beelink-eq.nix
    ../../../../modules/nixos/users/operator-8o.nix
  ];

  disko.devices.disk.flandre = {
    content = {
      format = "xfs";
      mountOptions = [
        "nofail"
        "x-systemd.automount"
        "x-systemd.device-timeout=10s"
        "x-systemd.mount-timeout=30s"
      ];
      mountpoint = "/mnt/flandre";
      type = "filesystem";
    };
    device = "/dev/disk/by-label/flandre";
    type = "disk";
  };

  hardware.facter.reportPath = ./facter.json;

  networking = {
    defaultGateway = {
      address = "192.168.1.1";
      interface = "br0";
    };
    hostName = "manash";
    interfaces.br0.ipv4.addresses = [
      {
        address = "192.168.1.28";
        prefixLength = 24;
      }
    ];
  };

  services = {

    knix = {
      labels = {
        "beta.kubernetes.io/instance-type" = "beelink-eq14";
        "node.kubernetes.io/instance-type" = "beelink-eq14";
      };
      nodeIP = "192.168.1.28,2a02:8424:7899:f201:b826:88ff:fe22:8b20";
    };
  };

  sops = {
    defaultSopsFile = ../../../../secrets/manash.enc.yaml;
    defaultSopsFormat = "yaml";

    secrets = {
      flux-age-key.sopsFile = ../../../../secrets/nishir/server.enc.yaml;
      flux-operator-web-client-secret.sopsFile = ../../../../secrets/nishir/server.enc.yaml;
    };
  };
}
