{
  imports = [
    ../../../../modules/nixos/profiles/agent.nix
    ../../../../modules/nixos/profiles/nishir.nix
    ../../../../modules/nixos/hardware/minisforum-um880-plus.nix
    ../../../../modules/nixos/users/operator-23o.nix
  ];

  hardware.facter.reportPath = ./facter.json;

  networking = {
    defaultGateway = {
      address = "192.168.1.1";
      interface = "br0";
    };
    hostName = "krensha";
    interfaces.br0.ipv4.addresses = [
      {
        address = "192.168.1.92";
        prefixLength = 24;
      }
    ];
  };

  services.knix = {
    labels = {
      "beta.kubernetes.io/instance-type" = "minisforum-um880-plus";
      "node.kubernetes.io/instance-type" = "minisforum-um880-plus";
    };
    nodeIP = "192.168.1.92,2a02:8424:7899:f201:602a:e0ff:fe2d:3a5c";
    serverAddr = "https://192.168.1.28:9345";
  };

  sops = {
    defaultSopsFile = ../../../../secrets/hosts/krensha.enc.yaml;
    defaultSopsFormat = "yaml";
  };

  system.stateVersion = "26.05";
}
