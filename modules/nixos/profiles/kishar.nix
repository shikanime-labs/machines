{ config, pkgs, ... }:

let
  monitoring = pkgs.callPackage ../../lib/monitoring.nix { };
in
{
  imports = [
    ./cluster.nix
    ./distributed.nix
    ./forgejo.nix
    ../users/builder.nix
    ../users/nishir.nix
  ];

  services.vmagent.prometheusConfig.scrape_configs =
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

  sops.secrets.rke2-token.sopsFile = ../../../secrets/kishar.enc.yaml;
}
