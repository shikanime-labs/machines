{ lib, ... }:

with lib;

{
  options.services.knix = {
    auditPolicy = mkOption {
      default = null;
      description = "The kube-apiserver audit policy passed to RKE2";
      type = types.nullOr (types.attrsOf types.raw);
    };
    charts = mkOption {
      default = { };
      description = "Rendered chart configuration used by Knix modules";
      type = types.attrsOf (
        types.submodule {
          options = {
            createNamespace = mkOption {
              default = true;
              description = "Whether the chart should create its namespace";
              type = types.bool;
            };
            extraDeploy = mkOption {
              default = [ ];
              description = "Extra resources deployed alongside the chart via RKE2 extraDeploy";
              type = types.listOf types.attrs;
            };
            failurePolicy = mkOption {
              default = null;
              description = "The chart failure policy passed through to RKE2";
              type = types.nullOr types.str;
            };
            hash = mkOption {
              description = "The chart hash";
              type = types.str;
            };
            name = mkOption {
              description = "The chart release name";
              type = types.str;
            };
            repo = mkOption {
              description = "The chart repository";
              type = types.str;
            };
            targetNamespace = mkOption {
              default = "flux-system";
              description = "The target namespace for the chart";
              type = types.str;
            };
            values = mkOption {
              default = { };
              description = "Rendered values for the chart";
              type = types.attrsOf types.raw;
            };
            version = mkOption {
              description = "The chart version";
              type = types.str;
            };
          };
        }
      );
    };
    clusterCidr = mkOption {
      default = "10.244.0.0/16";
      description = "The IPv4 pod CIDR passed to RKE2";
      type = types.str;
    };
    clusterCidrIPv6 = mkOption {
      default = "fd00::/56";
      description = "The IPv6 pod CIDR passed to RKE2";
      type = types.str;
    };
    enable = mkEnableOption "Knix opinionated RKE2 server";
    extraConfig = mkOption {
      default = { };
      description = ''
        Extra RKE2 flags expressed as an attrset of flag name to value.
        String values render as --name=value. List values are comma
        joined: --name=v1,v2. Boolean true renders as bare --name.
        Merged from all knix modules and joined into
        services.rke2.extraFlags by mkExtraFlags.
      '';
      type = types.attrsOf (types.either types.str (types.either types.bool (types.listOf types.str)));
    };
    interface = mkOption {
      default = "enp1s0";
      description = "The WAN interface used for firewall policy";
      type = types.str;
    };
    labels = mkOption {
      default = { };
      description = "The node labels applied to RKE2 nodes";
      type = types.attrsOf types.str;
    };
    manifests = mkOption {
      default = { };
      description = "Manifest settings used by Knix modules";
      type = types.attrsOf (
        types.submodule {
          options.content = mkOption {
            default = { };
            description = "Rendered manifest content";
            type = types.attrsOf types.raw;
          };
        }
      );
    };
    nodeCidrMaskSize = mkOption {
      default = 24;
      description = "The IPv4 node CIDR mask size passed to the controller manager";
      type = types.int;
    };
    nodeCidrMaskSizeIPv6 = mkOption {
      default = 64;
      description = "The IPv6 node CIDR mask size passed to the controller manager";
      type = types.int;
    };
    nodeIP = mkOption {
      default = null;
      description = "The node IPs passed to RKE2";
      type = types.nullOr types.str;
    };
    role = mkOption {
      default = "server";
      description = "The RKE2 node role";
      type = types.enum [
        "agent"
        "server"
      ];
    };
    serverAddr = mkOption {
      default = "";
      description = "The server address passed to RKE2";
      type = types.str;
    };
    serviceCidr = mkOption {
      default = "10.96.0.0/12,fd01::/112";
      description = "The service CIDR passed to RKE2";
      type = types.str;
    };
    tokenFile = mkOption {
      default = null;
      description = "The token file passed to RKE2";
      type = types.nullOr types.path;
    };
  };
}
