{
  imports = [
    ../../../../modules/nixos/profiles/agent.nix
    ../../../../modules/nixos/profiles/nishir.nix
    ../../../../modules/nixos/hardware/minisforum-um880-plus.nix
    ../../../../modules/nixos/users/operator-24o.nix
  ];
  hardware.facter.reportPath = ./facter.json;
  networking = {
    defaultGateway = {
      address = "192.168.1.1";
      interface = "br0";
    };
    hostName = "kirvesh";
    interfaces.br0.ipv4.addresses = [
      {
        address = "192.168.1.93";
        prefixLength = 24;
      }
    ];
  };
  services.rke2 = {
    nodeIP = "192.168.1.93,2a02:8424:7899:f201:1c2f:1bff:fe69:133";
    nodeLabel = [
      "beta.kubernetes.io/instance-type=minisforum-um880-plus"
      "node.kubernetes.io/instance-type=minisforum-um880-plus"
    ];
    serverAddr = "https://192.168.1.28:9345";
  };
  sops = {
    defaultSopsFile = ../../../../secrets/hosts/kirvesh.enc.yaml;
    defaultSopsFormat = "yaml";
  };
  system.stateVersion = "26.05";
}
