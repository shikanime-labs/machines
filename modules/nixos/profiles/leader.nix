{ config, pkgs, ... }:

let
  json = pkgs.formats.json { };
in
{
  imports = [ ./cluster.nix ];

  services = {
    knix = {
      addons.flux.operator.extraConfig.web.configSecretName = "flux-operator-web";
      role = "server";
    };

    tailscale.serve.enable = true;
  };

  sops = {
    secrets = {
      flux-age-key = {
        inherit (config.sops.secrets.rke2-token) sopsFile;
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
      };

      flux-operator-web-client-secret = {
        inherit (config.sops.secrets.rke2-token) sopsFile;
        restartUnits = [ "systemd-tmpfiles-setup.service" ];
      };
    };

    templates = {
      "flux-operator-config.json".file = json.generate "flux-operator-config.json" {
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
