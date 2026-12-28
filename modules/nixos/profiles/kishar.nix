{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  monitoring = pkgs.callPackage ../../lib/monitoring.nix { };
in
{
  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -i br+ -s 192.168.1.27,192.168.1.77,192.168.1.80 -j nixos-fw-accept
    ip6tables -A nixos-fw -i br+ -s fd7a:115c:a1e0::272b:571d,fd7a:115c:a1e0::962b:ed55,fd7a:115c:a1e0::b22b:8042 -j nixos-fw-accept
  '';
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

  sops.secrets = {
    flux-age-key = mkIf (config.services.knix.role == "server") {
      sopsFile = ../../../secrets/kishar/server.enc.yaml;
    };

    flux-operator-web-client-secret = mkIf (config.services.knix.role == "server") {
      sopsFile = ../../../secrets/kishar/server.enc.yaml;
    };

    rke2-token.sopsFile = ../../../secrets/kishar.enc.yaml;
  };

  systemd.services.rke2-server.unitConfig.RequiresMountsFor = [
    "/var/lib/kubelet"
    "/var/lib/rancher"
  ];
}
