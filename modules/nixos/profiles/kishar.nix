{ config, pkgs, ... }:

let
  monitoring = pkgs.callPackage ../../lib/monitoring.nix { };
in
{
  imports = [ ./cluster.nix ];

  sops.secrets.rke2-token.sopsFile = ../../../secrets/kishar.enc.yaml;

  services = {
    knix.addons.flux.instance.extraConfig.instance.sync = {
      interval = "1m";
      kind = "GitRepository";
      path = "clusters/kishar/overlays/tailnet";
      ref = "refs/heads/main";
      url = "https://github.com/shikanime-labs/manifests.git";
    };

    tailscale.serve = {
      enable = true;
      services.kishar = {
        advertised = true;
        endpoints = {
          "tcp:6443" = "tcp://127.0.0.1:6443";
          "tcp:9345" = "tcp://127.0.0.1:9345";
        };
      };
    };

    vmagent.prometheusConfig.scrape_configs =
      let
        labels = {
          hostName = config.networking.hostName;
          cluster = "kishar";
        };
      in
      [
        (monitoring.mkCominScrapeConfig labels)
        (monitoring.mkNodeScrapeConfig labels)
      ];
  };
}
