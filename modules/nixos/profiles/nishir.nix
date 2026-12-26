{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  json = pkgs.formats.json { };
  monitoring = pkgs.callPackage ../../lib/monitoring.nix { };
in
{
  imports = [ ./seccomp.nix ];

  services = {
    knix = {
      addons.flux.instance.extraConfig.instance.sync = {
        interval = "1m";
        kind = "GitRepository";
        path = "clusters/nishir/overlays/tailnet";
        ref = "refs/heads/main";
        url = "https://github.com/shikanime-labs/manifests.git";
      };

      coredns.extraConfig = {
        nodelocal.extraClusterDomains = [
          "ts.net"
          "i.shikanime.studio"
        ];

        servers = [
          {
            plugins = [
              { name = "errors"; }
              {
                configBlock = "lameduck 10s";
                name = "health";
              }
              { name = "ready"; }
              {
                configBlock = ''
                  pods insecure
                  fallthrough in-addr.arpa ip6.arpa
                  ttl 30
                '';
                name = "kubernetes";
                parameters = "in-addr.arpa ip6.arpa";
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
            port = 53;
            zones = [
              {
                use_tcp = true;
                zone = ".";
              }
            ];
          }
          {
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
                configBlock = ''
                  success 1024
                  denial 1024
                  serve_stale 10m
                  prefetch 1 1m 10%
                '';
                name = "cache";
                parameters = 30;
              }
              {
                name = "kubernetes";
                parameters = "cluster.local";
              }
              {
                configBlock = ''
                  max_fails 3
                  expire 10m
                  health_check 5s
                '';
                name = "forward";
                parameters = ". 10.96.99.99";
              }
              { name = "loop"; }
            ];
            port = 53;
            zones = [
              { zone = "ts.net"; }
              { zone = "i.shikanime.studio"; }
            ];
          }
        ];
      };

      extraConfig = mkIf (config.services.knix.role == "server") {
        etcd-s3 = true;
        etcd-s3-config-secret = "rke2-etcd-snapshot-s3-config";
      };
    };

    tailscale.serve.services.nishir = {
      advertised = true;
      endpoints = {
        "tcp:6443" = "tcp://127.0.0.1:6443";
        "tcp:9345" = "tcp://127.0.0.1:9345";
      };
    };

    vmagent.prometheusConfig.scrape_configs =
      let
        labels = {
          cluster = "nishir";
          hostName = config.networking.hostName;
        };
      in
      [
        (monitoring.mkCominScrapeConfig labels)
        (monitoring.mkNodeScrapeConfig labels)
      ];
  };

  sops = {
    secrets = {
      etcd-s3-access-key = mkIf (config.services.knix.role == "server") {
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
        sopsFile = ../../../secrets/nishir.enc.yaml;
      };

      etcd-s3-bucket = mkIf (config.services.knix.role == "server") {
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
        sopsFile = ../../../secrets/nishir.enc.yaml;
      };

      etcd-s3-endpoint = mkIf (config.services.knix.role == "server") {
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
        sopsFile = ../../../secrets/nishir.enc.yaml;
      };

      etcd-s3-region = mkIf (config.services.knix.role == "server") {
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
        sopsFile = ../../../secrets/nishir.enc.yaml;
      };

      etcd-s3-secret-key = mkIf (config.services.knix.role == "server") {
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
        sopsFile = ../../../secrets/nishir.enc.yaml;
      };

      flux-age-key = mkIf (config.services.knix.role == "server") {
        sopsFile = ../../../secrets/nishir/server.enc.yaml;
      };

      flux-operator-web-client-secret = mkIf (config.services.knix.role == "server") {
        sopsFile = ../../../secrets/nishir/server.enc.yaml;
      };

      rke2-token.sopsFile = ../../../secrets/nishir.enc.yaml;
    };

    templates."rke2-etcd-snapshot-s3-config.json" = mkIf (config.services.knix.role == "server") {
      file = json.generate "rke2-etcd-snapshot-s3-config.json" {
        apiVersion = "v1";
        kind = "Secret";
        metadata = {
          name = "rke2-etcd-snapshot-s3-config";
          namespace = "kube-system";
        };
        stringData = {
          etcd-s3-access-key = config.sops.placeholder.etcd-s3-access-key;
          etcd-s3-bucket = config.sops.placeholder.etcd-s3-bucket;
          etcd-s3-endpoint = config.sops.placeholder.etcd-s3-endpoint;
          etcd-s3-region = config.sops.placeholder.etcd-s3-region;
          etcd-s3-secret-key = config.sops.placeholder.etcd-s3-secret-key;
        };
        type = "etcd.k3s.cattle.io/s3-config-secret";
      };
    };
  };

  systemd.tmpfiles.rules = mkIf (config.services.knix.role == "server") [
    "L+ /var/lib/rancher/rke2/server/manifests/rke2-etcd-snapshot-s3-config.json - - - - ${
      config.sops.templates."rke2-etcd-snapshot-s3-config.json".path
    }"
  ];
}
