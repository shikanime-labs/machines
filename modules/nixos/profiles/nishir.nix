{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  monitoring = pkgs.callPackage ../../lib/monitoring.nix { };
in
{
  imports = [ ./cluster.nix ];

  sops = {
    secrets = {
      flux-operator-web-client-secret = mkIf (config.services.knix.role == "server") {
        sopsFile = ../../../secrets/nishir.enc.yaml;
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
      };

      rke2-token.sopsFile = ../../../secrets/nishir.enc.yaml;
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

  systemd.tmpfiles.rules = mkIf (config.services.knix.role == "server") [
    "L+ /var/lib/rancher/rke2/server/manifests/flux-operator-config.json - - - - ${
      config.sops.templates."flux-operator-config.json".path
    }"
  ];

  services = {
    knix = {
      addons.flux.instance.extraConfig.instance.sync = {
        interval = "1m";
        kind = "GitRepository";
        path = "clusters/nishir/overlays/tailnet";
        ref = "refs/heads/main";
        url = "https://github.com/shikanime-labs/manifests.git";
      };

      addons.flux.operator.extraConfig.web.configSecretName = "flux-operator-web";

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
    };

    tailscale.serve = mkIf (config.services.knix.role == "server") {
      enable = true;
      services.nishir = {
        advertised = true;
        endpoints = {
          "tcp:6443" = "tcp://127.0.0.1:6443";
          "tcp:9345" = "tcp://127.0.0.1:9345";
        };
      };
    };

    vmagent.prometheusConfig.scrape_configs =
      let
        labels = {
          hostName = config.networking.hostName;
          cluster = "nishir";
        };
      in
      [
        (monitoring.mkCominScrapeConfig labels)
        (monitoring.mkNodeScrapeConfig labels)
      ];
  };
}
