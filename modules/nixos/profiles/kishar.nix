{ config, pkgs, ... }:

let
  monitoring = pkgs.callPackage ../../lib/monitoring.nix { };
in
{
  services = {
    knix.addons.flux.instance.extraConfig.instance.sync = {
      interval = "1m";
      kind = "GitRepository";
      path = "clusters/kishar/overlays/tailnet";
      ref = "refs/heads/main";
      url = "https://github.com/shikanime-labs/manifests.git";
    };

    tailscale.serve.services.kishar = {
      advertised = true;
      endpoints = {
        "tcp:6443" = "tcp://127.0.0.1:6443";
        "tcp:9345" = "tcp://127.0.0.1:9345";
      };
    };

    vmagent.prometheusConfig.scrape_configs =
      let
        labels = {
          cluster = "kishar";
          hostName = config.networking.hostName;
        };
      in
      [
        (monitoring.mkCominScrapeConfig labels)
        (monitoring.mkNodeScrapeConfig labels)
      ];
  };

  sops.secrets.rke2-token.sopsFile = ../../../secrets/kishar/server.enc.yaml;
}
