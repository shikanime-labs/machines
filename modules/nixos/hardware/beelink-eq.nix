{ pkgs, ... }:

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
  # NIC performance tuning: hardware offloads + RPS for both Intel i226-V ports.
  systemd.services.network-nic-performance = {
    after = [ "network-online.target" ];
    description = "Enable NIC hardware offloads and RPS";
    script = ''
      for iface in enp1s0 enp2s0; do
        ip link show "$iface" >/dev/null 2>&1 || continue
        ${pkgs.ethtool}/bin/ethtool -K "$iface" rx-udp-gro-forwarding on rx-gro-list off
        ${pkgs.ethtool}/bin/ethtool -K "$iface" tso on gso on sg on tx on rx on 2>/dev/null || true
        for rxq in /sys/class/net/"$iface"/queues/rx-*; do
          echo f > "$rxq"/rps_cpus 2>/dev/null || true
        done
      done
    '';
    serviceConfig = {
      RemainAfterExit = true;
      Restart = "on-failure";
      RestartSec = "5s";
      Type = "oneshot";
    };
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
  };
}
