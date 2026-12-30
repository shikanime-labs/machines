{ config, lib, ... }:

with lib;

let
  cfg = config.services.knix;
in
{
  config = mkIf cfg.addons.flux.enable {
    services.knix.charts = {
      flux = {
        inherit (cfg.addons.flux.instance) version;
        createNamespace = true;
        failurePolicy = "abort";
        hash = "sha256-A7ojoUGwSKt+Vi+kFFroNroUxrJzHdLdbrYidHgg8gs=";
        name = "flux-instance";
        repo = "oci://ghcr.io/controlplaneio-fluxcd/charts/flux-instance";
        targetNamespace = "flux-system";
        values = recursiveUpdate {
          instance = {
            cluster.networkPolicy = true;
            distribution = {
              registry = "ghcr.io/fluxcd";
              version = cfg.addons.flux.version;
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
          };
        } cfg.addons.flux.instance.extraConfig;
      };
      "flux-operator" = {
        inherit (cfg.addons.flux.operator) version;
        createNamespace = true;
        failurePolicy = "abort";
        hash = "sha256-gt8bZ5oLw05lbUXGTzf6NBppAVuuKl9L9LH4jeROpkM=";
        name = "flux-operator";
        repo = "oci://ghcr.io/controlplaneio-fluxcd/charts/flux-operator";
        targetNamespace = "flux-system";
        values = cfg.addons.flux.operator.extraConfig;
      };
    };
  };
  options.services.knix.addons.flux = mkOption {
    default = { };
    description = "Flux addon settings";
    type = types.submodule {
      options = {
        enable = mkEnableOption "Flux addon" // {
          default = true;
        };
        instance = {
          extraConfig = mkOption {
            default = { };
            description = "Additional Flux instance chart values";
            type = types.attrsOf types.raw;
          };
          version = mkOption {
            default = "0.46.0";
            description = "Flux instance chart version";
            type = types.str;
          };
        };
        operator = {
          extraConfig = mkOption {
            default = { };
            description = "Additional Flux operator chart values";
            type = types.attrsOf types.raw;
          };
          version = mkOption {
            default = "0.46.0";
            description = "Flux operator chart version";
            type = types.str;
          };
        };
        version = mkOption {
          default = "2.8.8";
          description = "Flux chart version";
          type = types.str;
        };
      };
    };
  };
}
