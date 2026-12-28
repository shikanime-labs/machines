{ lib, pkgs, ... }:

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
    ./machine.nix
    ./monitoring.nix
    ../users/commander.nix
    ../users/shikanime.nix
  ];

  networking.firewall.allowedTCPPorts = [
    8642
    9900
  ];

  services = {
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

      canal.extraConfig.flannel.resources.requests = {
        cpu = "100m";
        memory = "64Mi";
      };

      enable = true;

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
  };

  systemd.services = {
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
}
