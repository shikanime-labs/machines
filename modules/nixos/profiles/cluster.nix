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
    ../users/nishir.nix
  ];

  networking = {
    interfaces.br0.wakeOnLan.enable = true;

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
  };

  services = {
    knix = {
      addons.flux.operator.extraConfig.web.configSecretName = "flux-operator-web";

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

      manifests.rke2-snapshot-controller-config.content = {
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

      multus.extraConfig.pod.resources = {
        enabled = true;
        multus.requests = {
          cpu = "50m";
          memory = "16Mi";
        };
      };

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
    };

    comin = {
      enable = true;
      buildTimeout = 10800;
      evalTimeout = 3600;
      exporter.listen_address = "127.0.0.1";
      remotes = [
        {
          name = "github";
          url = "https://github.com/shikanime-labs/machines.git";
          poller.period = 600;
        }
        {
          name = "forgejo";
          url = "https://forgejo.i.shikanime.studio/shikanime-labs/machines.git";
        }
      ];
    };

    # Local host metrics pipeline: node_exporter -> vmagent -> vminsert.
    prometheus.exporters = {
      node = {
        enable = true;
        listenAddress = "127.0.0.1";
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
        enabledCollectors = [
          "interrupts"
          "processes"
          "systemd"
          "tcpstat"
        ];
      };
      process.enable = true;
      smartctl.enable = true;
      systemd.enable = true;
    };

    tailscale.serve.enable = config.services.knix.role == "server";

    vmagent = {
      enable = true;
      extraArgs = [ "-enableTCP6" ];
      remoteWrite.url = "https://metrics.i.shikanime.studio/insert/0/prometheus";
    };

    vlagent = {
      enable = true;
      remoteWrite.url = "https://logs.i.shikanime.studio/insert/native";
      # Collect host logs incl. /var/log/pods/** (k8s container stdout: envoy
      # dataplane, controllers). Without a glob the file collector ingests nothing.
      extraArgs = [
        "-fileCollector.glob=/var/log/**/*.log"
        "-tmpDataPath=/var/cache/vlagent"
      ];
    };
  };

  sops = {
    secrets = {
      flux-age-key = mkIf (config.services.knix.role == "server") {
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
      };

      flux-operator-web-client-secret = mkIf (config.services.knix.role == "server") {
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
      };
    };

    templates = mkIf (config.services.knix.role == "server") {
      "flux-operator-config.json".file = (pkgs.formats.json { }).generate "flux-operator-config.json" {
        apiVersion = "v1";
        kind = "Secret";
        metadata = {
          name = "flux-operator-web";
          namespace = "flux-system";
        };
        type = "Opaque";
        stringData."config.yaml" = builtins.toJSON {
          apiVersion = "web.fluxcd.controlplane.io/v1";
          kind = "Config";
          spec = {
            baseURL = "https://flux.i.shikanime.studio";
            authentication = {
              type = "OAuth2";
              oauth2 = {
                provider = "OIDC";
                clientID = "flux";
                clientSecret = config.sops.placeholder."flux-operator-web-client-secret";
                issuerURL = "https://accounts.i.shikanime.studio";
                scopes = [
                  "openid"
                  "profile"
                  "email"
                  "groups"
                  "offline_access"
                ];
              };
            };
          };
        };
      };

      "flux-sops-age.json".file = (pkgs.formats.json { }).generate "flux-sops-age.json" {
        apiVersion = "v1";
        kind = "Secret";
        metadata = {
          name = "sops-age";
          namespace = "flux-system";
        };
        stringData."age.agekey" = config.sops.placeholder.flux-age-key;
        type = "Opaque";
      };
    };
  };

  systemd.tmpfiles.rules = [
    "a+ /var/log/pods - - - - user:vlagent:rX"
    "a+ /var/log/pods - - - - default:user:vlagent:rX"
    "d /var/lib/node_exporter/textfile_collector 0755 root root -"
  ]
  ++ optionals (config.services.knix.role == "server") [
    "L+ /var/lib/rancher/rke2/server/manifests/flux-operator-config.json - - - - ${
      config.sops.templates."flux-operator-config.json".path
    }"
    "L+ /var/lib/rancher/rke2/server/manifests/flux-sops-age.json - - - - ${
      config.sops.templates."flux-sops-age.json".path
    }"
  ];

  systemd.services = {
    # CPU power series. node_exporter's rapl collector reads
    # /sys/class/powercap, where the energy counters are 0400 root and kernfs
    # ignores runtime chmod/chgrp — verified: even 0444 world-readable returns
    # EACCES to the exporter user. The collector therefore needs the DAC
    # bypass; group ownership cannot express the grant (#1671).
    prometheus-node-exporter.serviceConfig = {
      CapabilityBoundingSet = [ "CAP_DAC_READ_SEARCH" ];
      AmbientCapabilities = [ "CAP_DAC_READ_SEARCH" ];
    };

    tailscale-serve-a2a = {
      description = "Expose Hermes A2A agent via Tailscale serve";
      after = [
        "tailscaled.service"
        "tailscale-serve.service"
      ];
      wants = [ "tailscaled.service" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Restart = "on-failure";
        RestartSec = "5s";
        ExecStartPre = "+${tailscale-serve-wait}";
        ExecStart = "${tailscale-serve-sync} 9900";
      };
    };

    tailscale-serve-api = {
      description = "Expose Hermes api_server via Tailscale serve";
      after = [
        "tailscaled.service"
        "tailscale-serve.service"
      ];
      wants = [ "tailscaled.service" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Restart = "on-failure";
        RestartSec = "5s";
        ExecStartPre = "+${tailscale-serve-wait}";
        ExecStart = "${tailscale-serve-sync} 8642";
      };
    };
  };
}
