{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

{
  imports = [
    ./ai.nix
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
      addons.flux = {
        instance.extraConfig.instance.sync = {
          interval = "1m";
          kind = "GitRepository";
          path = "clusters/nishir/overlays/tailnet";
          ref = "refs/heads/main";
          url = "https://github.com/shikanime-labs/manifests.git";
        };

        operator.extraConfig.web.configSecretName = "flux-operator-web";
      };

      auditPolicy = {
        apiVersion = "audit.k8s.io/v1";
        kind = "Policy";
        rules = [
          {
            level = "None";
            verbs = [
              "get"
              "list"
              "watch"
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
          { level = "None"; }
        ];
      };

      coredns.extraConfig = {
        nodelocal.extraClusterDomains = [
          "ts.net"
          "i.shikanime.studio"
        ];

        servers = [
          {
            port = 53;
            zones = [
              {
                zone = ".";
                use_tcp = true;
              }
            ];
            plugins = [
              { name = "errors"; }
              {
                name = "health";
                configBlock = "lameduck 10s";
              }
              { name = "ready"; }
              {
                name = "kubernetes";
                parameters = "in-addr.arpa ip6.arpa";
                configBlock = ''
                  pods insecure
                  fallthrough in-addr.arpa ip6.arpa
                  ttl 30
                '';
              }
              {
                name = "prometheus";
                parameters = "0.0.0.0:9153";
              }
              {
                name = "forward";
                parameters = ". /etc/resolv.conf";
              }
              {
                name = "cache";
                parameters = 30;
              }
              { name = "loop"; }
              { name = "reload"; }
              { name = "loadbalance"; }
            ];
          }
          {
            port = 53;
            zones = [
              { zone = "ts.net"; }
              { zone = "i.shikanime.studio"; }
            ];
            plugins = [
              { name = "errors"; }
              {
                name = "rewrite";
                parameters = "name a2a.automata.i.shikanime.studio automata-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name accounts.i.shikanime.studio authelia-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name api.automata.i.shikanime.studio automata-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name authelia.i.shikanime.studio authelia-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name automata.i.shikanime.studio automata-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name bazarr.i.shikanime.studio bazarr-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name copyparty.i.shikanime.studio copyparty-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name dns.i.shikanime.studio blocky.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name flux.i.shikanime.studio flux-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name forgejo.i.shikanime.studio forgejo-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name gitea-mirror.i.shikanime.studio gitea-mirror-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name grafana.i.shikanime.studio grafana-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name honcho.i.shikanime.studio honcho-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name immich.i.shikanime.studio immich-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name inference.i.shikanime.studio inference-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name jellyfin.i.shikanime.studio jellyfin-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name lidarr.i.shikanime.studio lidarr-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name llama-cpp.i.shikanime.studio llama-cpp-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name lldap.i.shikanime.studio lldap-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name logs.i.shikanime.studio logs-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name longhorn.i.shikanime.studio longhorn-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name maintainerr.i.shikanime.studio maintainerr-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name matrix-discord-media.i.shikanime.studio matrix-discord-media.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name matrix.i.shikanime.studio matrix.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name mautrix-discord.i.shikanime.studio mautrix-discord-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name mautrix-googlechat.i.shikanime.studio mautrix-googlechat-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name mautrix-linkedin.i.shikanime.studio mautrix-linkedin-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name mautrix-meta.i.shikanime.studio mautrix-meta-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name mautrix-signal.i.shikanime.studio mautrix-signal-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name mautrix-slack.i.shikanime.studio mautrix-slack-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name mautrix-twitter.i.shikanime.studio mautrix-twitter-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name mautrix-whatsapp.i.shikanime.studio mautrix-whatsapp-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name metatube.i.shikanime.studio metatube-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name metrics.i.shikanime.studio grafana-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name prowlarr.i.shikanime.studio prowlarr-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name qbittorrent.i.shikanime.studio qbittorrent-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name radarr.i.shikanime.studio radarr-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name seerr.i.shikanime.studio seerr-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name sonarr.i.shikanime.studio sonarr-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name syncthing.i.shikanime.studio syncthing-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name vaultwarden.i.shikanime.studio vaultwarden-gateway.taila659a.ts.net";
              }
              {
                name = "rewrite";
                parameters = "name whisparr.i.shikanime.studio whisparr-gateway.taila659a.ts.net";
              }
              {
                name = "cache";
                parameters = 30;
                configBlock = ''
                  success 1024
                  denial 1024
                  serve_stale 10m
                  prefetch 1 1m 10%
                '';
              }
              {
                name = "kubernetes";
                parameters = "cluster.local";
              }
              {
                name = "forward";
                parameters = ". 10.96.99.99";
                configBlock = ''
                  max_fails 3
                  expire 10m
                  health_check 5s
                '';
              }
              { name = "loop"; }
            ];
          }
        ];
      };

      canal = {
        backend = "host-gw";
        extraConfig.flannel.resources.requests = {
          cpu = "100m";
          memory = "64Mi";
        };
      };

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
    };

    comin = {
      enable = true;
      buildTimeout = 10800;
      evalTimeout = 3600;
      # Node exporter listens on localhost only — vmagent scrapes from 127.0.0.1.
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
        extraFlags = [
          "--collector.textfile.directory=/var/lib/node_exporter/textfile_collector"
        ];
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

    vmagent = {
      enable = true;
      extraArgs = [ "-enableTCP6" ];
      prometheusConfig.scrape_configs = [
        {
          job_name = "comin";
          static_configs = [ { targets = [ "127.0.0.1:4243" ]; } ];
          relabel_configs = [
            {
              target_label = "instance";
              replacement = config.networking.hostName;
            }
            {
              target_label = "cluster";
              replacement = "nishir";
            }
          ];
        }
        {
          job_name = "node";
          static_configs = [ { targets = [ "127.0.0.1:9100" ]; } ];
          # Every host scrapes 127.0.0.1:9100 and remoteWrites the SAME
          # instance label, so VM merges all nodes into one series → garbage
          # rates. Rewrite to a unique per-host identity + real cluster label.
          relabel_configs = [
            {
              target_label = "instance";
              replacement = config.networking.hostName;
            }
            {
              target_label = "cluster";
              replacement = "nishir";
            }
            # Match the vmks bundled node rules, which select
            # job="node-exporter".
            {
              target_label = "job";
              replacement = "node-exporter";
            }
          ];
        }
      ];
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
    secrets.flux-operator-web-client-secret = mkIf (config.services.knix.role == "server") {
      sopsFile = ../../../secrets/machine.enc.yaml;
      restartUnits = [ "systemd-tmpfiles-setup.service" ];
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
    };
  };

  systemd.tmpfiles.rules = [
    "a+ /var/log/pods - - - - user:vlagent:rX"
    "a+ /var/log/pods - - - - default:user:vlagent:rX"
    "d /var/lib/node_exporter/textfile_collector 0755 root root -"
  ]
  ++ (optionals (config.services.knix.role == "server") [
    "L+ /var/lib/rancher/rke2/server/manifests/flux-operator-config.json - - - - ${
      config.sops.templates."flux-operator-config.json".path
    }"
  ]);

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

    node-dns-probe = {
      description = "Live node resolver probe for node_exporter textfile";
      after = [
        "network-online.target"
        "systemd-resolved.service"
      ];
      wants = [ "network-online.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = toString (
          pkgs.writeShellScript "node-dns-probe" ''
            set -eu
            dir=/var/lib/node_exporter/textfile_collector
            tmp=$dir/node-dns-probe.prom.tmp
            out=$dir/node-dns-probe.prom
            start=$(date +%s%3N)
            if resolvectl query registry.k8s.io --cache=no >/dev/null 2>&1; then
              rc=1
              ms=$(( $(date +%s%3N) - start ))
            else
              rc=0
              ms=0
            fi
            {
              printf 'node_dns_probe_success %d\n' "$rc"
              printf 'node_dns_probe_duration_milliseconds %d\n' "$ms"
            } > "$tmp"
            mv "$tmp" "$out"
          ''
        );
      };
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
        Type = "oneshot";
        RemainAfterExit = true;
        Restart = "on-failure";
        RestartSec = "5s";
      };
      script = ''
        ${getExe pkgs.tailscale} serve --yes --bg --https=9900 http://127.0.0.1:9900
      '';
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
        Type = "oneshot";
        RemainAfterExit = true;
        Restart = "on-failure";
        RestartSec = "5s";
      };
      script = ''
        ${getExe pkgs.tailscale} serve --yes --bg --https=8642 http://127.0.0.1:8642
      '';
    };
  };

  systemd.timers.node-dns-probe = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "3min";
      OnUnitActiveSec = "2min";
      AccuracySec = "15s";
      RandomizedDelaySec = "30s";
    };
  };
}
