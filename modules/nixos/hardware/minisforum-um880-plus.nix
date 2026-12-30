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
    rke2.extraFlags = [
      "--kubelet-arg=kube-reserved=cpu=500m,memory=2Gi"
      "--kubelet-arg=system-reserved=cpu=250m,memory=1Gi"
      "--kubelet-arg=eviction-hard=memory.available<2Gi"
      # The AMD GPU driver cannot report device health; the kubelet retries every 5 s.
      "--kubelet-arg=feature-gates=ResourceHealthStatus=false,ResourceHealthStatusMessage=false"
    ];
  };
  systemd.network.links."10-um880-plus-lan" = {
    linkConfig.Name = "lan0";
    matchConfig.Driver = "r8169";
  };
}
