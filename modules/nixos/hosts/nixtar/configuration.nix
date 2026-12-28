{
  imports = [
    ../../../../modules/nixos/profiles/graphical.nix
    ../../../../modules/nixos/hardware/razer-blade.nix
    ../../../../modules/nixos/users/meika.nix
    ../../../../modules/nixos/users/shikanime.nix
    ../../../../modules/nixos/users/shika.nix
    ../../../../modules/nixos/users/operator-13o.nix
  ];

  # Windows dual-boot: mount Windows partition read-only
  fileSystems = {
    "/" = {
      device = "/dev/disk/by-uuid/db554498-9db3-4070-a9a8-d11c73059810";
      fsType = "ext4";
    };
    "/boot" = {
      device = "/dev/disk/by-uuid/2E33-B8AC";
      fsType = "vfat";
    };
  };

  hardware = {
    nvidia.prime = {
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
    };

    # The openrazer module creates an `openrazer` group whose members come ONLY
    # from hardware.openrazer.users. Without shika listed, openrazer-daemon.service
    # exits 1 ("User is not a member of the openrazer group") and the user service
    # hits start-limit-hit at boot. Host-specific, so set it here rather than the
    # shared hardware module.
    openrazer.users = [ "shika" ];
  };

  networking = {
    firewall.allowedTCPPorts = [
      8642
      9900
    ];
    hostName = "nixtar";
  };

  # Re-enable the setuid pkexec wrapper so GUI tools that escalate via
  # pkexec (gparted, etc.) can gain root from a non-root desktop session.
  security.polkit.enablePkexecWrapper = true;

  services = {
    knix = {
      addons.flux.instance.extraConfig.instance = {
        # knix's default patch makes Flux need a decryption key, which nixtar
        # doesn't have.
        kustomize.patches = [ ];
        sync = {
          interval = "1m";
          kind = "GitRepository";
          path = "clusters/anshar/overlays/local";
          ref = "refs/heads/main";
          url = "https://github.com/shikanime-labs/manifests.git";
        };
      };
      enable = true;
      interface = "tailscale0";
      labels = {
        "beta.kubernetes.io/instance-type" = "razer-blade-17";
        "node.kubernetes.io/instance-type" = "razer-blade-17";
      };
      nodeIP = "100.74.187.101,fd7a:115c:a1e0::9c3a:bb66";
    };
  };

  sops = {
    defaultSopsFile = ../../../../secrets/nixtar.enc.yaml;
    defaultSopsFormat = "yaml";
  };

  system.stateVersion = "26.05";
}
