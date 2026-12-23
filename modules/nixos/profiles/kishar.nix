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

  sops.secrets.rke2-token.sopsFile = ../../../secrets/kishar.enc.yaml;

  services.vmagent.prometheusConfig.scrape_configs =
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
}
