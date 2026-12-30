_:

{
  # RKE2 kubelet reserves scaled to this hardware class; without them
  # allocatable equals physical RAM and a large pod can OOM system daemons.
  boot = {
    binfmt.emulatedSystems = [ "aarch64-linux" ];
    kernelParams = [ "usb-storage.quirks=152d:a578:u" ];
    loader = {
      efi.canTouchEfiVariables = true;
      systemd-boot.enable = true;
    };
  };
  disko.devices.disk.main = {
    content = {
      partitions = {
        ESP = {
          content = {
            format = "vfat";
            mountOptions = [ "umask=0077" ];
            mountpoint = "/boot";
            type = "filesystem";
          };
          size = "1G";
          type = "EF00";
        };
        root = {
          content = {
            format = "xfs";
            mountpoint = "/";
            type = "filesystem";
          };
          size = "100%";
        };
      };
      type = "gpt";
    };
    device = "/dev/nvme0n1";
    type = "disk";
  };
  hardware = {
    # Intel N150 needs firmware plus userspace graphics/QSV libraries so the
    # Jellyfin pod can use VAAPI/QSV via /dev/dri/renderD128.
    enableRedistributableFirmware = true;
    graphics = {
      enable = true;
      enable32Bit = true;
    };
  };
  networking = {
    # balance-alb (mode 6): aggregates both 2.5G NICs without switch-side LACP.
    # The NETGEAR MS308 is unmanaged — balance-alb handles load balancing
    # entirely in the Linux driver via ARP negotiation.
    bonds.bond0 = {
      driverOptions = {
        miimon = "100";
        mode = "balance-alb";
      };
      interfaces = [
        "enp1s0"
        "enp2s0"
      ];
    };
    bridges.br0.interfaces = [ "bond0" ];
    useNetworkd = true;
  };
  services = {
    fstrim.enable = true;
    rke2.extraFlags = [
      "--kubelet-arg=kube-reserved=cpu=250m,memory=1536Mi"
      "--kubelet-arg=system-reserved=cpu=250m,memory=1Gi"
      "--kubelet-arg=eviction-hard=memory.available<500Mi"
    ];
  };
}
