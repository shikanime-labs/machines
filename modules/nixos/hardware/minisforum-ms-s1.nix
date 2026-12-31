{ pkgs, ... }:

{
  # RKE2 kubelet reserves scaled to this hardware class; without them
  # allocatable equals physical RAM and a large pod can OOM system daemons.
  boot = {
    binfmt.emulatedSystems = [ "aarch64-linux" ];
    kernel.sysctl = {
      "net.core.busy_poll" = 50;
      "net.core.busy_read" = 50;
      "vm.compact_unevictable_allowed" = 0;
    };
    kernelModules = [ "thunderbolt-net" ];
    # Strix Halo has no dedicated VRAM: the iGPU carves its working set out of
    # the 128GB unified LPDDR5X via GTT. The defaults cap GTT at roughly half
    # of RAM, which is not enough to keep a large model resident. Give the
    # iGPU the full 128GiB ceiling (gttsize is MiB) with a matching TTM page
    # limit (128GiB / 4KiB pages) — GTT is demand-paged, so this is an upper
    # bound, not a reservation; pages commit only when the GPU touches them.
    kernelParams = [
      "amdgpu.gttsize=131072"
      "ttm.pages_limit=33554432"
      "iommu=pt"
    ];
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
  # GPU observability and compute-verification tooling.
  environment.systemPackages = with pkgs; [
    rocmPackages.rocminfo
    rocmPackages.rocm-smi
  ];
  # OpenCL via the ROCm runtime ICD; firmware so compute reaches
  # /dev/dri/renderD128 (Mesa GL/Vulkan userspace comes from nixos-hardware's
  # common-gpu-amd).
  hardware = {
    amdgpu.opencl.enable = true;
    enableRedistributableFirmware = true;
  };
  networking = {
    bonds.bond0 = {
      # Realtek RTL8127. Names assumed to match the Beelink enumeration —
      # confirm with `ip -br link` on first boot before install.
      driverOptions = {
        miimon = "100";
        mode = "balance-alb";
      };
      interfaces = [
        "enp97s0"
        "enp98s0"
      ];
    };
    bridges = {
      br0.interfaces = [ "bond0" ];
      br1.interfaces = [ "thunderbolt0" ];
    };
    # balance-alb (mode 6): aggregates both 10G NICs without switch-side LACP,
    # same reason as the Beelinks — the NETGEAR MS308 is unmanaged.
    useNetworkd = true;
  };
  services = {
    fstrim.enable = true;
    rke2.extraFlags = [
      "--kubelet-arg=kube-reserved=cpu=1000m,memory=2Gi"
      "--kubelet-arg=system-reserved=cpu=500m,memory=1536Mi"
      "--kubelet-arg=eviction-hard=memory.available<3Gi"
      # The AMD GPU driver cannot report device health; the kubelet retries every 5 s.
      "--kubelet-arg=feature-gates=ResourceHealthStatus=false,ResourceHealthStatusMessage=false"
    ];
  };
  systemd.network.networks."40-br1" = {
    linkConfig.RequiredForOnline = "no";
    matchConfig.Name = "br1";
    networkConfig.ConfigureWithoutCarrier = "yes";
  };
}
