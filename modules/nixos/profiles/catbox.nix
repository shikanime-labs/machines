{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ../../nixos/virtualisation/containerdisk.nix
    ./server.nix
  ];

  containerdisk = {
    name = "ghcr.io/shikanime-labs/machines/catbox";
    settings.LABELS = {
      "org.opencontainers.image.description" = "catbox KubeVirt containerdisk";
      "org.opencontainers.image.licenses" = "AGPL-3.0-or-later";
      "org.opencontainers.image.source" = "https://github.com/shikanime-labs/machines";
    };
  };

  environment = {
    sessionVariables = {
      AGENT_BROWSER_ARGS = "--no-sandbox,--disable-gpu";
      AGENT_BROWSER_EXECUTABLE_PATH = lib.getExe pkgs.brave;
      inherit (config.home-manager.users.operator-6o.services.hermes-agent.environment) KUBECONFIG;
    };

    systemPackages = with pkgs; [
      agent-browser
      kubectl
      nodejs
      yarn
    ];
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

  networking.hostName = "catbox";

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
    defaultSopsFile = ../../../secrets/catbox.enc.yaml;
    defaultSopsFormat = "yaml";
  };

  systemd.services.linger-users.after = [ "home-manager-operator\\x2d6o.service" ];

  users = {
    groups.qemu.gid = 107;
    users.operator-6o.extraGroups = [ "qemu" ];
  };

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
