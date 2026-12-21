{ pkgs, ... }:

{
  boot = {
    binfmt.emulatedSystems = [ "aarch64-linux" ];

    kernel.sysctl = {
      "net.core.busy_poll" = 50;
      "net.core.busy_read" = 50;
      "vm.compact_unevictable_allowed" = 0;
    };

    kernelParams = [
      "amdgpu.gttsize=98304"
      "ttm.pages_limit=25165824"
      "iommu=pt"
    ];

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

  environment.systemPackages = with pkgs; [
    rocmPackages.rocminfo
    rocmPackages.rocm-smi
  ];

  hardware = {
    amdgpu.opencl.enable = true;
    enableRedistributableFirmware = true;
  };

  networking = {
    bridges.br0.interfaces = [ "lan0" ];
    useNetworkd = true;
  };

  services = {
    fstrim.enable = true;

    knix.extraConfig.kubelet-arg = [
      "kube-reserved=cpu=500m,memory=2Gi"
      "system-reserved=cpu=250m,memory=1Gi"
      "eviction-hard=memory.available<2Gi"
    ];
  };

  systemd.network.links."10-um880-plus-lan" = {
    matchConfig.Driver = "r8169";
    linkConfig.Name = "lan0";
  };
}
