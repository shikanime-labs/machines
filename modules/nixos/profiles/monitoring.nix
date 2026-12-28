{ config, ... }:

{
  services = {
    journald.upload = {
      enable = true;
      settings.Upload = {
        ServerCertificateFile = "-";
        ServerKeyFile = "-";
        TrustedCertificateFile = config.security.pki.caBundle;
        URL = "https://logs.i.shikanime.studio:443/insert/journald";
      };
    };
    # Local host metrics pipeline: node_exporter -> vmagent -> vminsert.
    prometheus.exporters = {
      node = {
        disabledCollectors = [
          "bcachefs"
          "fibrechannel"
          "infiniband"
          "ipvs"
          "mdadm"
          "nfsd"
          "os"
          "tapestats"
          "zfs"
        ];
        enable = true;
        enabledCollectors = [
          "interrupts"
          "processes"
          "systemd"
          "tcpstat"
        ];
        listenAddress = "127.0.0.1";
      };
      process.enable = true;
      smartctl.enable = true;
      systemd.enable = true;
    };
    vmagent = {
      enable = true;
      extraArgs = [ "-enableTCP6" ];
      remoteWrite.url = "https://metrics.i.shikanime.studio/insert/0/prometheus";
    };
  };
  systemd = {
    # CPU power series. node_exporter's rapl collector reads
    # /sys/class/powercap, where the energy counters are 0400 root and kernfs
    # ignores runtime chmod/chgrp — verified: even 0444 world-readable returns
    # EACCES to the exporter user. The collector therefore needs the DAC
    # bypass; group ownership cannot express the grant (#1671).
    services.prometheus-node-exporter.serviceConfig = {
      AmbientCapabilities = [ "CAP_DAC_READ_SEARCH" ];
      CapabilityBoundingSet = [ "CAP_DAC_READ_SEARCH" ];
    };
    tmpfiles.rules = [ "d /var/lib/node_exporter/textfile_collector 0755 root root -" ];
  };
}
