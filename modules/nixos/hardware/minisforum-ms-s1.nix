{ pkgs, ... }:

{
  # RKE2 kubelet reserves scaled to this hardware class; without them
  # allocatable equals physical RAM and a large pod can OOM system daemons.
  services.knix.extraConfig.kubelet-arg = [
    "kube-reserved=cpu=1000m,memory=2Gi"
    "system-reserved=cpu=500m,memory=1536Mi"
    "eviction-hard=memory.available<3Gi"
  ];

  boot = {
    binfmt.emulatedSystems = [ "aarch64-linux" ];

    kernelModules = [ "thunderbolt-net" ];

    # Strix Halo has no dedicated VRAM: the iGPU carves its working set out of
    # the 128GB unified LPDDR5X via GTT, with no memcg charge, so a growing
    # working set starves the node without tripping the kubelet. Hold the iGPU
    # to a 64GiB ceiling (gttsize is MiB) with a matching TTM page limit
    # (64GiB / 4KiB pages): about twice halogen-flash's GTT set at
    # HALOGEN_KV_POOL_POSITIONS=2097152, so growth fails inside halogen instead
    # (shikanime-labs/manifests#4069).
    kernelParams = [
      "amdgpu.gttsize=65536"
      "ttm.pages_limit=16777216"
      "iommu=pt"
    ];

    kernel.sysctl = {
      "net.core.busy_poll" = 50;
      "net.core.busy_read" = 50;
      "vm.compact_unevictable_allowed" = 0;
    };

    loader = {
      efi.canTouchEfiVariables = true;
      systemd-boot.enable = true;
    };
  };

  disko.devices.disk.main = {
    type = "disk";
    device = "/dev/nvme0n1";
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          size = "1G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };
        root = {
          size = "100%";
          content = {
            type = "filesystem";
            format = "xfs";
            mountpoint = "/";
          };
        };
      };
    };
  };

  # OpenCL via the ROCm runtime ICD; firmware so compute reaches
  # /dev/dri/renderD128 (Mesa GL/Vulkan userspace comes from nixos-hardware's
  # common-gpu-amd).
  hardware = {
    amdgpu.opencl.enable = true;
    enableRedistributableFirmware = true;
  };

  # GPU observability and compute-verification tooling.
  environment.systemPackages = with pkgs; [
    rocmPackages.rocminfo
    rocmPackages.rocm-smi
  ];

  networking = {
    bonds.bond0 = {
      # Realtek RTL8127. Names assumed to match the Beelink enumeration —
      # confirm with `ip -br link` on first boot before install.
      interfaces = [
        "enp97s0"
        "enp98s0"
      ];
      driverOptions = {
        mode = "balance-alb";
        miimon = "100";
      };
    };

    bridges = {
      br0.interfaces = [ "bond0" ];
      br1.interfaces = [ "thunderbolt0" ];
    };

    # balance-alb (mode 6): aggregates both 10G NICs without switch-side LACP,
    # same reason as the Beelinks — the NETGEAR MS308 is unmanaged.
    useNetworkd = true;
  };

  services.fstrim.enable = true;

  systemd = {
    network.networks."40-br1" = {
      matchConfig.Name = "br1";
      linkConfig.RequiredForOnline = "no";
      networkConfig.ConfigureWithoutCarrier = "yes";
    };

    services.amdgpu-gtt-textfile = {
      description = "Export amdgpu GTT usage for node_exporter";
      script = ''
        echo "amdgpu_gtt_used_bytes $(cat /sys/class/drm/card0/device/mem_info_gtt_used)" \
          > /var/lib/node_exporter/textfile_collector/amdgpu-gtt.prom
      '';
      serviceConfig.Type = "oneshot";
    };

    timers.amdgpu-gtt-textfile = {
      wantedBy = [ "timers.target" ];
      timerConfig.OnCalendar = "minutely";
    };

    # NIC performance tuning: hardware offloads + RPS for both RTL8127 ports.
    services.network-nic-performance = {
      after = [ "network-online.target" ];
      description = "Enable NIC hardware offloads and RPS";
      script = ''
        for iface in enp97s0 enp98s0; do
          ip link show "$iface" >/dev/null 2>&1 || continue
          ${pkgs.ethtool}/bin/ethtool -K "$iface" rx-udp-gro-forwarding on rx-gro-list off
          ${pkgs.ethtool}/bin/ethtool -K "$iface" tso on gso on sg on tx on rx on 2>/dev/null || true
          for rxq in /sys/class/net/"$iface"/queues/rx-*; do
            echo ffff > "$rxq"/rps_cpus 2>/dev/null || true
          done
        done
      '';
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        Restart = "on-failure";
        RestartSec = "5s";
      };
      wantedBy = [ "multi-user.target" ];
      wants = [ "network-online.target" ];
    };
  };
}
