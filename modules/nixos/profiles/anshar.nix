{ config, pkgs, ... }:

let
  monitoring = pkgs.callPackage ../../lib/monitoring.nix { };
in
{
  services = {
    knix.addons = {
      flux.instance.extraConfig.instance = {
        kustomize.patches = [ ];
        sync = {
          interval = "1m";
          kind = "GitRepository";
          path = "clusters/anshar/overlays/local";
          ref = "refs/heads/main";
          url = "https://github.com/shikanime-labs/manifests.git";
        };
      };
      longhorn.enable = false;
    };
    vmagent.prometheusConfig.scrape_configs = [
      (monitoring.mkNodeScrapeConfig {
        cluster = "anshar";
        hostName = config.networking.hostName;
      })
    ];
  };
}
