{
  imports = [
    ../../../../modules/nixos/profiles/agent.nix
    ../../../../modules/nixos/profiles/nishir.nix
    ../../../../modules/nixos/hardware/minisforum-ms-s1.nix
    ../../../../modules/nixos/users/operator-20o.nix
  ];

  networking = {
    defaultGateway = {
      address = "192.168.1.1";
      interface = "br0";
    };
    hostName = "kushira";
    interfaces.br0.ipv4.addresses = [
      {
        address = "192.168.1.91";
        prefixLength = 24;
      }
    ];
  };

  services = {
    knix = {
      labels = {
        "beta.kubernetes.io/instance-type" = "minisforum-ms-s1";
        "node.kubernetes.io/instance-type" = "minisforum-ms-s1";
      };
      nodeIP = "192.168.1.91,2a02:8424:7899:f201:f07d:1bff:fedb:5354";
      serverAddr = "https://192.168.1.28:9345";
    };
  };

  sops = {
    defaultSopsFile = ../../../../secrets/hosts/kushira.enc.yaml;
    defaultSopsFormat = "yaml";
  };

  system.stateVersion = "26.05";
  systemd.network.networks."40-br1".address = [ "10.66.0.2/29" ];
}
