{
  imports = [
    ../../../../modules/nixos/profiles/follower.nix
    ../../../../modules/nixos/profiles/nishir.nix
    ../../../../modules/nixos/hardware/beelink-eq.nix
    ../../../../modules/nixos/users/operator-9o.nix
  ];

  disko.devices.disk.patchouli = {
    type = "disk";
    device = "/dev/disk/by-label/patchouli";
    content = {
      type = "filesystem";
      format = "xfs";
      mountpoint = "/mnt/patchouli";
      mountOptions = [
        "nofail"
        "x-systemd.automount"
        "x-systemd.device-timeout=10s"
        "x-systemd.mount-timeout=30s"
      ];
    };
  };

  hardware.facter.reportPath = ./facter.json;

  networking = {
    hostName = "ashira";
    defaultGateway = {
      address = "192.168.1.1";
      interface = "br0";
    };
    interfaces.br0.ipv4.addresses = [
      {
        address = "192.168.1.60";
        prefixLength = 24;
      }
    ];
  };

  services = {

    knix = {
      nodeIP = "192.168.1.60,2a02:8424:7899:f201:f4a2:28ff:fef1:a1d2";
      serverAddr = "https://192.168.1.28:9345";
      labels = {
        "beta.kubernetes.io/instance-type" = "beelink-eq14";
        "node.kubernetes.io/instance-type" = "beelink-eq14";
      };
    };
  };

  sops = {
    defaultSopsFile = ../../../../secrets/ashira.enc.yaml;
    defaultSopsFormat = "yaml";
    secrets.flux-age-key.sopsFile = ../../../../secrets/nishir/server.enc.yaml;
  };
}
