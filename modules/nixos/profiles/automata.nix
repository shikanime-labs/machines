{ ... }:

{
  imports = [
    ../../nixos/virtualisation/containerdisk.nix
    ./server.nix
  ];

  containerdisk = {
    name = "ghcr.io/shikanime-labs/machines/automata";
    settings.LABELS = {
      "org.opencontainers.image.description" = "automata KubeVirt containerdisk";
      "org.opencontainers.image.licenses" = "AGPL-3.0-or-later";
      "org.opencontainers.image.source" = "https://github.com/shikanime-labs/machines";
    };
  };

  fileSystems = {
    "/home/operator-6o" = {
      device = "/dev/disk/by-label/hermes-data";
      fsType = "ext4";
      neededForBoot = true;
    };

    "/var/lib/sops-nix" = {
      device = "sops-key";
      fsType = "virtiofs";
      neededForBoot = true;
      options = [ "ro" ];
    };
  };

  networking = {
    firewall.allowedTCPPorts = [
      8642
      8644
      9120
      9900
    ];
    hostName = "automata";
  };

  # PR #2074 gives operator-6o passwordless sudo; keep it scoped to the agent
  # user instead of the blanket wheel exemption on this internet-facing VM.
  security.sudo.extraRules = [
    {
      commands = [
        {
          command = "ALL";
          options = [ "NOPASSWD" ];
        }
      ];
      users = [ "operator-6o" ];
    }
  ];

  services = {
    openssh = {
      enable = true;
      openFirewall = true;
    };
  };

  sops = {
    age.keyFile = "/var/lib/sops-nix/key.txt";
    defaultSopsFile = ../../../secrets/automata.enc.yaml;
    defaultSopsFormat = "yaml";
  };

  systemd.services.linger-users.after = [ "home-manager-operator\\x2d6o.service" ];

  virtualisation = {
    diskSize = 32768;
    docker = {
      autoPrune.enable = true;
      rootless = {
        enable = true;
        setSocketVariable = true;
      };
    };
  };
}
