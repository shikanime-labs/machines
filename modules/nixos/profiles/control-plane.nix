{ config, pkgs, ... }:

let
  json = pkgs.formats.json { };
  auditPolicy = json.generate "audit-policy" {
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
in
{
  environment.etc."rancher/rke2/audit-policy.yaml".source = auditPolicy;
  services = {
    rke2 = {
      autoDeployCharts = {
        flux = {
          createNamespace = true;
          extraFieldDefinitions.spec.failurePolicy = "abort";
          hash = "sha256-A7ojoUGwSKt+Vi+kFFroNroUxrJzHdLdbrYidHgg8gs=";
          name = "flux-instance";
          repo = "oci://ghcr.io/controlplaneio-fluxcd/charts/flux-instance";
          targetNamespace = "flux-system";
          version = "0.46.0";
        };
        flux-operator = {
          createNamespace = true;
          extraFieldDefinitions.spec.failurePolicy = "abort";
          hash = "sha256-gt8bZ5oLw05lbUXGTzf6NBppAVuuKl9L9LH4jeROpkM=";
          name = "flux-operator";
          repo = "oci://ghcr.io/controlplaneio-fluxcd/charts/flux-operator";
          targetNamespace = "flux-system";
          version = "0.46.0";
        };
      };
      extraFlags = [
        "--cluster-cidr=10.244.0.0/16"
        "--cluster-cidr=fd00::/56"
        # Multus must be the first CNI plugin so it can delegate to canal
        "--cni=multus"
        "--cni=canal"
        "--ingress-controller=none"
        # Expose controller manager for prometheus to scrape metrics
        "--kube-controller-manager-arg=bind-address=0.0.0.0"
        "--kube-controller-manager-arg=node-cidr-mask-size-ipv4=24"
        "--kube-controller-manager-arg=node-cidr-mask-size-ipv6=64"
        # Expose scheduler for prometheus to scrape metrics
        "--kube-scheduler-arg=bind-address=0.0.0.0"
        "--secrets-encryption"
        "--service-cidr=10.96.0.0/12,fd01::/112"
        # Enable RKE2 supervisor metrics
        "--supervisor-metrics"
      ];
      manifests = {
        rke2-multus-config.content = {
          apiVersion = "helm.cattle.io/v1";
          kind = "HelmChartConfig";
          metadata = {
            name = "rke2-multus";
            namespace = "kube-system";
          };
          spec.valuesContent = builtins.toJSON {
            pod.resources = {
              enabled = true;
              multus.requests = {
                cpu = "50m";
                memory = "16Mi";
              };
            };
            # Multus meta-plugin + Whereabouts IPAM. Gives selected pods a second
            # interface on the LAN bridge (br0) for local-network exposure (e.g. Jellyfin UPnP).
            rke2-whereabouts = {
              enabled = true;
              priorityClassName = "system-node-critical";
            };
          };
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
      role = "server";
    };
    vmagent.prometheusConfig.scrape_configs = [
      {
        job_name = "kube-etcd";
        metrics_path = "/metrics";
        relabel_configs = [
          {
            replacement = config.networking.hostName;
            target_label = "instance";
          }
        ];
        scheme = "http";
        static_configs = [ { targets = [ "127.0.0.1:2381" ]; } ];
      }
      {
        job_name = "kube-proxy";
        metrics_path = "/metrics";
        relabel_configs = [
          {
            replacement = config.networking.hostName;
            target_label = "instance";
          }
        ];
        scheme = "http";
        static_configs = [ { targets = [ "127.0.0.1:10249" ]; } ];
      }
    ];
  };
  systemd.services.rke2-server.restartTriggers = [ auditPolicy ];
}
