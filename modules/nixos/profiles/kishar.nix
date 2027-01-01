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
  services = {
    rke2 = mkIf (config.services.rke2.role == "server") {
      autoDeployCharts.flux.values.instance = {
        cluster.networkPolicy = true;
        distribution = {
          registry = "ghcr.io/fluxcd";
          version = "2.8.8";
        };
        kustomize.patches = [
          {
            patch = builtins.toJSON [
              {
                op = "add";
                path = "/spec/decryption";
                value = {
                  provider = "sops";
                  secretRef.name = "sops-age";
                };
              }
            ];
            target.kind = "Kustomization";
          }
        ];
        sync = {
          interval = "1m";
          kind = "GitRepository";
          path = "clusters/kishar/overlays/tailnet";
          ref = "refs/heads/release-unstable";
          url = "https://github.com/shikanime-labs/manifests.git";
        };
      };
      manifests.rke2-coredns-config.content = {
        apiVersion = "helm.cattle.io/v1";
        kind = "HelmChartConfig";
        metadata = {
          name = "rke2-coredns";
          namespace = "kube-system";
        };
        spec.valuesContent = builtins.toJSON {
          nodelocal.enabled = true;
          prometheus.service.enabled = true;
        };
      };
    };
    tailscale.serve.services.kishar = {
      advertised = true;
      endpoints = {
        "tcp:6443" = "tcp://127.0.0.1:6443";
        "tcp:9345" = "tcp://127.0.0.1:9345";
      };
    };
    vmagent.prometheusConfig.scrape_configs =
      let
        labels = {
          cluster = "kishar";
          hostName = config.networking.hostName;
        };
      in
      [
        (monitoring.mkCominScrapeConfig labels)
        (monitoring.mkNodeScrapeConfig labels)
      ];
  };
  sops.secrets = {
    flux-age-key = mkIf (config.services.rke2.role == "server") {
      sopsFile = ../../../secrets/clusters/kishar/server.enc.yaml;
    };
    flux-operator-web-client-secret = mkIf (config.services.rke2.role == "server") {
      sopsFile = ../../../secrets/clusters/kishar/server.enc.yaml;
    };
    rke2-token.sopsFile = ../../../secrets/clusters/kishar/node.enc.yaml;
  };
  systemd.services.rke2-server.unitConfig.RequiresMountsFor = [
    "/var/lib/kubelet"
    "/var/lib/rancher"
  ];
}
