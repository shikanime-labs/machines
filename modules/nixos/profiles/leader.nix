{ config, pkgs, ... }:

let
  json = pkgs.formats.json { };
in
{
  imports = [
    ./control-plane.nix
    ./node.nix
  ];
  services = {
    rke2 = {
      autoDeployCharts.flux-operator.values.web.configSecretName = "flux-operator-web";
      manifests.rke2-canal-config.content = {
        apiVersion = "helm.cattle.io/v1";
        kind = "HelmChartConfig";
        metadata = {
          name = "rke2-canal";
          namespace = "kube-system";
        };
        spec.valuesContent = builtins.toJSON {
          flannel = {
            backend = "host-gw";
            resources.requests = {
              cpu = "100m";
              memory = "64Mi";
            };
          };
        };
      };
    };
    tailscale.serve.enable = true;
  };
  sops = {
    secrets = {
      flux-age-key.restartUnits = [ "systemd-tmpfiles-setup.service" ];
      flux-operator-web-client-secret.restartUnits = [ "systemd-tmpfiles-setup.service" ];
    };
    templates = {
      "flux-operator-config.json".file = json.generate "flux-operator-config.json" {
        apiVersion = "v1";
        kind = "Secret";
        metadata = {
          name = "flux-operator-web";
          namespace = "flux-system";
        };
        stringData."config.yaml" = builtins.toJSON {
          apiVersion = "web.fluxcd.controlplane.io/v1";
          kind = "Config";
          spec = {
            authentication = {
              oauth2 = {
                clientID = "flux";
                clientSecret = config.sops.placeholder."flux-operator-web-client-secret";
                issuerURL = "https://accounts.i.shikanime.studio";
                provider = "OIDC";
                scopes = [
                  "openid"
                  "profile"
                  "email"
                  "groups"
                  "offline_access"
                ];
              };
              type = "OAuth2";
            };
            baseURL = "https://flux.i.shikanime.studio";
          };
        };
        type = "Opaque";
      };
      "flux-sops-age.json".file = json.generate "flux-sops-age.json" {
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
    "L+ /var/lib/rancher/rke2/server/manifests/flux-operator-config.json - - - - ${
      config.sops.templates."flux-operator-config.json".path
    }"
    "L+ /var/lib/rancher/rke2/server/manifests/flux-sops-age.json - - - - ${
      config.sops.templates."flux-sops-age.json".path
    }"
  ];
}
