_:

{
  boot = {
    # Silences Raspberry Pi firmware debug flooding on all RPi hosts through
    # fushi/nemishi/minish. 3 = warnings and above still appear.
    consoleLogLevel = 3;
    kernelParams = [
      # Older Raspberry Pi-class boards still need these cgroup knobs for RKE2.
      "cgroup_enable=cpuset"
      "cgroup_enable=memory"
      "cgroup_memory=1"
      # Disable USB runtime autosuspend; external SSD drops offline under load
      "usbcore.autosuspend=-1"
      # Bind SABRENT/JMicron enclosure to usb-storage, bypassing UASP
      "usb-storage.quirks=152d:a578:u"
    ];
  };
  networking = {
    # Single NIC bridge — all traffic (flannel, SSH, Longhorn) on one wire.
    bridges.br0.interfaces = [ "end0" ];
    useNetworkd = true;
  };
  nixpkgs.overlays = [
    (_: super: { makeModulesClosure = x: super.makeModulesClosure (x // { allowMissing = true; }); })
  ];
}
