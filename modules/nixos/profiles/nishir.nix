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
                configBlock = ''
                  match \.i\.shikanime\.studio\.taila659a\.ts\.net\.$
                  rcode NXDOMAIN
                  fallthrough
                '';
                name = "template";
                parameters = "ANY ANY";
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
            zones = [ { zone = "ts.net"; } ];
          }
          {
            plugins = [
              { name = "errors"; }
              {
                name = "rewrite";
                parameters = "name exact accounts.i.shikanime.studio authelia.envoy-gateway-system.svc.cluster.local";
              }
              {
                name = "rewrite";
                parameters = "name regex ^((a2a|api)\\.)?automata\\.i\\.shikanime\\.studio\\.$ hermes-agent.envoy-gateway-system.svc.cluster.local answer auto";
              }
              {
                name = "rewrite";
                parameters = "name exact dns.i.shikanime.studio blocky.envoy-gateway-system.svc.cluster.local";
              }
              {
                name = "rewrite";
                parameters = "name exact flux.i.shikanime.studio flux-operator.envoy-gateway-system.svc.cluster.local";
              }
              {
                name = "rewrite";
                parameters = "name exact logs.i.shikanime.studio victoria-logs.envoy-gateway-system.svc.cluster.local";
              }
              {
                name = "rewrite";
                parameters = "name exact metrics.i.shikanime.studio grafana.envoy-gateway-system.svc.cluster.local";
              }
              {
                name = "rewrite";
                parameters = "name regex ^(media\\.discord\\.)?matrix\\.i\\.shikanime\\.studio\\.$ synapse.envoy-gateway-system.svc.cluster.local answer auto";
              }
              {
                name = "rewrite";
                parameters = "name regex ^(copyparty|forgejo|gitea-mirror|grafana|inference|lldap|qbittorrent|syncthing)\\.i\\.shikanime\\.studio\\.$ {1}.envoy-gateway-system.svc.cluster.local answer auto";
              }
              {
                name = "rewrite";
                parameters = "name regex ^[a-z0-9-]+(\\.matrix)?\\.i\\.shikanime\\.studio\\.$ nishir.envoy-gateway-system.svc.cluster.local answer auto";
              }
              {
                name = "cache";
                parameters = 30;
              }
              {
                name = "kubernetes";
                parameters = "cluster.local";
              }
              {
                name = "forward";
                parameters = ". /etc/resolv.conf";
              }
              { name = "loop"; }
            ];
            port = 53;
            zones = [ { zone = "i.shikanime.studio"; } ];
          }
        ];
      };
      extraConfig = mkIf (config.services.knix.role == "server") {
        control-plane-resource-requests = [ "kube-apiserver-memory=3Gi" ];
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
        sopsFile = ../../../secrets/nishir/server.enc.yaml;
      };
      etcd-s3-bucket = mkIf (config.services.knix.role == "server") {
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
        sopsFile = ../../../secrets/nishir/server.enc.yaml;
      };
      etcd-s3-endpoint = mkIf (config.services.knix.role == "server") {
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
        sopsFile = ../../../secrets/nishir/server.enc.yaml;
      };
      etcd-s3-region = mkIf (config.services.knix.role == "server") {
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
        sopsFile = ../../../secrets/nishir/server.enc.yaml;
      };
      etcd-s3-secret-key = mkIf (config.services.knix.role == "server") {
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
        sopsFile = ../../../secrets/nishir/server.enc.yaml;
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
  systemd.tmpfiles = {
    rules = mkIf (config.services.knix.role == "server") [
      "L+ /var/lib/rancher/rke2/server/manifests/rke2-etcd-snapshot-s3-config.json - - - - ${
        config.sops.templates."rke2-etcd-snapshot-s3-config.json".path
      }"
    ];
    settings.seccomp."/var/lib/kubelet/seccomp/browser.json"."L+".argument = "${json.generate
      "browser.json"
      (
        import ../../lib/seccomp.nix {
          syscalls = [
            {
              action = "SCMP_ACT_ERRNO";
              errnoRet = 38;
              names = [
                "clone3"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              args = [
                {
                  index = 0;
                  op = "SCMP_CMP_MASKED_EQ";
                  value = 235012096;
                }
              ];
              names = [
                "clone"
                "unshare"
              ];
            }
            {
              action = "SCMP_ACT_ALLOW";
              names = [
                "chroot"
              ];
            }
          ];
        }
      )
    }";
  };
}
