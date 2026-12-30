{ config, lib, ... }:

with lib;

let
  cfg = config.services.knix;
in
{
  config = mkIf cfg.prometheus.enable {
    services =
      let
        scrapeConfigs = [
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
        ]
        ++ cfg.prometheus.extraScrapeConfigs;
      in
      {
        knix.extraConfig = mkIf (cfg.role == "server") {
          # Expose controller manager for prometheus to scrape metrics
          kube-controller-manager-arg = [ "bind-address=0.0.0.0" ];
          # Expose scheduler for prometheus to scrape metrics
          kube-scheduler-arg = [ "bind-address=0.0.0.0" ];
          # Enable RKE2 supervisor metrics
          supervisor-metrics = true;
        };
        prometheus = mkIf (cfg.role == "server") { inherit scrapeConfigs; };
        vmagent.prometheusConfig = mkIf (cfg.role == "server") { scrape_configs = scrapeConfigs; };
      };
  };
  options.services.knix.prometheus = mkOption {
    default = { };
    description = "prometheus settings";
    type = types.submodule {
      options = {
        enable = mkEnableOption "prometheus addon" // {
          default = true;
        };
        extraScrapeConfigs = mkOption {
          default = [ ];
          description = "Additional scrape configs appended to the built-in jobs";
          type = types.listOf types.raw;
        };
      };
    };
  };
}
