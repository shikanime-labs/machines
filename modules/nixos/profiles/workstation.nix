{ config, pkgs, ... }:

{
  imports = [ ./machine.nix ];

  programs.gnupg.agent = {
    enable = true;
    enableExtraSocket = true;
    pinentryPackage = pkgs.pinentry-all;
    settings.default-cache-ttl = 60 * 60;
  };

  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib
    ];
  };

  # Workstation observability: metrics + logs only, no k8s container paths.
  # comin intentionally absent — workstations deploy outside the cluster
  # channel.
  services = {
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

    vlagent = {
      enable = true;
      extraArgs = [
        "-fileCollector.glob=/var/log/*.log"
        "-tmpDataPath=/var/cache/vlagent"
      ];
      remoteWrite.url = "https://logs.i.shikanime.studio/insert/native";
    };

    vmagent = {
      enable = true;
      extraArgs = [ "-enableTCP6" ];
      prometheusConfig.scrape_configs = [
        {
          job_name = "node";
          relabel_configs = [
            {
              replacement = config.networking.hostName;
              target_label = "instance";
            }
            {
              replacement = "workstation";
              target_label = "cluster";
            }
            {
              replacement = "node-exporter";
              target_label = "job";
            }
          ];
          static_configs = [ { targets = [ "127.0.0.1:9100" ]; } ];
        }
      ];
      remoteWrite.url = "https://metrics.i.shikanime.studio/insert/0/prometheus";
    };
  };

  systemd.tmpfiles.rules = [ "d /var/lib/node_exporter/textfile_collector 0755 root root -" ];

  virtualisation.docker = {
    autoPrune.enable = true;
    enable = true;
    rootless = {
      enable = true;
      setSocketVariable = true;
    };
  };
}
