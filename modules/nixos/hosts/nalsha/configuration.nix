{
  imports = [
    ../../../../modules/nixos/profiles/follower.nix
    ../../../../modules/nixos/profiles/nishir.nix
    ../../../../modules/nixos/hardware/beelink-eq.nix
    ../../../../modules/nixos/users/operator-12o.nix
  ];

  disko.devices.disk.remilia = {
    content = {
      format = "xfs";
      mountOptions = [
        "nofail"
        "x-systemd.automount"
        "x-systemd.device-timeout=10s"
        "x-systemd.mount-timeout=30s"
      ];
      mountpoint = "/mnt/remilia";
      type = "filesystem";
    };
    device = "/dev/disk/by-label/remilia";
    type = "disk";
  };

  hardware.facter.reportPath = ./facter.json;

  networking = {
    defaultGateway = {
      address = "192.168.1.1";
      interface = "br0";
    };
    hostName = "nalsha";
    interfaces.br0.ipv4.addresses = [
      {
        address = "192.168.1.64";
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
      nodeIP = "192.168.1.64,2a02:8424:7899:f201:d401:edff:febb:57bc";
      serverAddr = "https://192.168.1.28:9345";
    };
  };

  sops = {
    defaultSopsFile = ../../../../secrets/nalsha.enc.yaml;
    defaultSopsFormat = "yaml";

    secrets = {
      flux-age-key.sopsFile = ../../../../secrets/nishir/server.enc.yaml;
      flux-operator-web-client-secret.sopsFile = ../../../../secrets/nishir/server.enc.yaml;
    };
  };
}
