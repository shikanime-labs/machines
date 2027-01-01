{ config, pkgs, ... }:

let
  monitoring = pkgs.callPackage ../../lib/monitoring.nix { };
in
{
  boot.kernelModules = [ "wireguard" ];
  networking.firewall.allowedUDPPorts =
    let
      wireguardIPv6Port = 51821;
      wireguardPort = 51820;
    in
    [
      wireguardPort
      wireguardIPv6Port
    ];
  services = {
    rke2 = {
      autoDeployCharts.flux.values.instance = {
        cluster.networkPolicy = true;
        distribution = {
          registry = "ghcr.io/fluxcd";
          version = "2.8.8";
        };
        kustomize.patches = [ ];
        sync = {
          interval = "1m";
          kind = "GitRepository";
          path = "clusters/anshar/overlays/local";
          ref = "refs/heads/release-unstable";
          url = "https://github.com/shikanime-labs/manifests.git";
        };
      };
      manifests = {
        rke2-canal-config.content = {
          apiVersion = "helm.cattle.io/v1";
          kind = "HelmChartConfig";
          metadata = {
            name = "rke2-canal";
            namespace = "kube-system";
          };
          spec.valuesContent = builtins.toJSON {
            flannel = {
              backend = "wireguard";
              resources.requests = {
                cpu = "100m";
                memory = "64Mi";
              };
            };
          };
        };
        rke2-coredns-config.content = {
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
    };
    vmagent.prometheusConfig.scrape_configs = [
      (monitoring.mkNodeScrapeConfig {
        cluster = "anshar";
        hostName = config.networking.hostName;
      })
    ];
  };
}
