{
  imports = [
    ../../../../modules/nixos/profiles/cluster.nix
    ../../../../modules/nixos/profiles/control-plane.nix
    ../../../../modules/nixos/profiles/anshar.nix
    ../../../../modules/nixos/profiles/graphical.nix
    ../../../../modules/nixos/profiles/inference.nix
    ../../../../modules/nixos/hardware/razer-blade.nix
    ../../../../modules/nixos/users/meika.nix
    ../../../../modules/nixos/users/shikanime.nix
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
    # from hardware.openrazer.users. Without shikanime listed, openrazer-daemon.service
    # exits 1 ("User is not a member of the openrazer group") and the user service
    # hits start-limit-hit at boot. Host-specific, so set it here rather than the
    # shared hardware module.
    openrazer.users = [ "shikanime" ];
  };
  networking = {
    firewall.interfaces.tailscale0 = {
      allowedTCPPortRanges =
        let
          nodePorts = {
            from = 30000;
            to = 32767;
          };
        in
        [ nodePorts ];
      allowedTCPPorts =
        let
          canalHealthPort = 9099;
          etcdClientPort = 2379;
          etcdMetricsPort = 2381;
          etcdPeerPort = 2380;
          kubeApiserverPort = 6443;
          kubeletPort = 10250;
          rke2SupervisorPort = 9345;
        in
        [
          etcdClientPort
          etcdPeerPort
          etcdMetricsPort
          kubeApiserverPort
          canalHealthPort
          rke2SupervisorPort
          kubeletPort
        ];
    };
    hostName = "nixtar";
  };
  # Re-enable the setuid pkexec wrapper so GUI tools that escalate via
  # pkexec (gparted, etc.) can gain root from a non-root desktop session.
  security.polkit.enablePkexecWrapper = true;
  services = {
    rke2 = {
      nodeIP = "100.74.187.101,fd7a:115c:a1e0::9c3a:bb66";
      nodeLabel = [
        "beta.kubernetes.io/instance-type=razer-blade-17"
        "node.kubernetes.io/instance-type=razer-blade-17"
      ];
    };
    tzupdate.enable = true;
  };
  sops = {
    defaultSopsFile = ../../../../secrets/hosts/nixtar.enc.yaml;
    defaultSopsFormat = "yaml";
  };
  system.stateVersion = "26.05";
}
