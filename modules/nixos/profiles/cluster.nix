{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  tailscale-serve-wait = pkgs.writeShellScript "tailscale-serve-wait" ''
    until ${getExe pkgs.tailscale} status --json 2>/dev/null | grep -q '"BackendState": *"Running"'; do
      sleep 1
    done
  '';

  tailscale-serve-sync = pkgs.writeShellScript "tailscale-serve-sync" ''
    set -euo pipefail
    port=$1
    while true; do
      name=$(${getExe pkgs.tailscale} status --self --json | grep -m1 '"DNSName"' | cut -d'"' -f4 || true)
      name="''${name%.}"
      if [ -n "$name" ] && ! ${getExe pkgs.tailscale} serve status | grep -q "^https://$name:$port "; then
        ${getExe pkgs.tailscale} serve --yes --bg --https="$port" http://127.0.0.1:$port
      fi
      sleep 60
    done
  '';
in
{
  imports = [
    ./distributed.nix
    ./forgejo.nix
    ./server.nix
    ./wifi.nix
    ../users/builder.nix
    ../users/shikanime.nix
  ];

  networking = {
    # Ingress filtering on the cluster bridge.
    firewall = {
      allowedTCPPorts = [
        8642
        9900
      ];

      extraCommands = ''
        iptables -I INPUT -i br+ -j ACCEPT
        ip6tables -I INPUT -i br+ -j ACCEPT
        iptables -I FORWARD -i br+ -j ACCEPT
        ip6tables -I FORWARD -i br+ -j ACCEPT
      '';
      extraStopCommands = ''
        iptables -D INPUT -i br+ -j ACCEPT 2>/dev/null || true
        ip6tables -D INPUT -i br+ -j ACCEPT 2>/dev/null || true
        iptables -D FORWARD -i br+ -j ACCEPT 2>/dev/null || true
        ip6tables -D FORWARD -i br+ -j ACCEPT 2>/dev/null || true
      '';
    };

    interfaces.br0.wakeOnLan.enable = true;
  };

  services = {
    comin = {
      buildTimeout = 10800;
      enable = true;
      evalTimeout = 3600;
      exporter.listen_address = "127.0.0.1";
      remotes = [
        {
          name = "github";
          poller.period = 600;
          url = "https://github.com/shikanime-labs/machines.git";
        }
        {
          name = "forgejo";
          url = "https://forgejo.i.shikanime.studio/shikanime-labs/machines.git";
        }
      ];
    };

    journald.upload = {
      enable = true;
      settings.Upload = {
        ServerCertificateFile = "-";
        ServerKeyFile = "-";
        TrustedCertificateFile = config.security.pki.caBundle;
        URL = "https://logs.i.shikanime.studio:443/insert/journald";
      };
    };

    knix = {
      auditPolicy = {
        apiVersion = "audit.k8s.io/v1";
        kind = "Policy";
        rules = [
          {
            level = "Metadata";
            resources = [
              {
                group = "";
                resources = [
                  "secrets"
                  "serviceaccounts/token"
                ];
              }
              {
                group = "rbac.authorization.k8s.io";
                resources = [
                  "clusterroles"
                  "clusterrolebindings"
                  "roles"
                  "rolebindings"
                ];
              }
            ];
          }
          {
            level = "Metadata";
            verbs = [
              "create"
              "update"
              "patch"
              "delete"
              "deletecollection"
            ];
          }
          {
            level = "None";
            verbs = [
              "get"
              "list"
              "watch"
            ];
          }
          { level = "None"; }
        ];
      };

      canal = {
        backend = "host-gw";
        extraConfig.flannel.resources.requests = {
          cpu = "100m";
          memory = "64Mi";
        };
      };

      enable = true;

      # Bridge interface — flannel, firewall, and sysctl rules all target br0.
      # Bonded on Beelink (bond0 -> br0), single-NIC on RPi (end0 -> br0).
      interface = "br0";

      manifests = {
        # RKE2 1.36.7 retries this chart forever: it forces conflicts without
        # server-side apply, which Helm refuses. Fixed in RKE2 1.36.8.
        rke2-runtimeclasses-config.content = {
          apiVersion = "helm.cattle.io/v1";
          kind = "HelmChartConfig";
          metadata = {
            name = "rke2-runtimeclasses";
            namespace = "kube-system";
          };
          spec.forceConflicts = false;
        };
        rke2-snapshot-controller-config.content = {
          apiVersion = "helm.cattle.io/v1";
          kind = "HelmChartConfig";
          metadata = {
            name = "rke2-snapshot-controller";
            namespace = "kube-system";
          };
          spec.valuesContent = builtins.toJSON {
            controller.resources.requests = {
              cpu = "10m";
              memory = "64Mi";
            };
          };
        };
      };

      multus.extraConfig = {
        pod.resources = {
          enabled = true;
          multus.requests = {
            cpu = "50m";
            memory = "16Mi";
          };
        };
        rke2-whereabouts.priorityClassName = "system-node-critical";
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

  systemd.services = {
    # CPU power series. node_exporter's rapl collector reads
    # /sys/class/powercap, where the energy counters are 0400 root and kernfs
    # ignores runtime chmod/chgrp — verified: even 0444 world-readable returns
    # EACCES to the exporter user. The collector therefore needs the DAC
    # bypass; group ownership cannot express the grant (#1671).
    prometheus-node-exporter.serviceConfig = {
      AmbientCapabilities = [ "CAP_DAC_READ_SEARCH" ];
      CapabilityBoundingSet = [ "CAP_DAC_READ_SEARCH" ];
    };

    tailscale-serve-a2a = {
      after = [
        "tailscaled.service"
        "tailscale-serve.service"
      ];
      description = "Expose Hermes A2A agent via Tailscale serve";
      serviceConfig = {
        ExecStart = "${tailscale-serve-sync} 9900";
        ExecStartPre = "+${tailscale-serve-wait}";
        Restart = "on-failure";
        RestartSec = "5s";
      };
      wantedBy = [ "multi-user.target" ];
      wants = [ "tailscaled.service" ];
    };

    tailscale-serve-api = {
      after = [
        "tailscaled.service"
        "tailscale-serve.service"
      ];
      description = "Expose Hermes api_server via Tailscale serve";
      serviceConfig = {
        ExecStart = "${tailscale-serve-sync} 8642";
        ExecStartPre = "+${tailscale-serve-wait}";
        Restart = "on-failure";
        RestartSec = "5s";
      };
      wantedBy = [ "multi-user.target" ];
      wants = [ "tailscaled.service" ];
    };
  };

  systemd.tmpfiles.rules = [ "d /var/lib/node_exporter/textfile_collector 0755 root root -" ];
}
