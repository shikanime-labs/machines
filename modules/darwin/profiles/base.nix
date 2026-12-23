{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  # Defaults (cpu, cpufreq, diskstats, filesystem, loadavg, meminfo,
  # netdev, stat, systemd, processes, thermal_zone) — same set the
  # victoria-metrics-k8s-stack node-exporter DaemonSet uses on servers.
  vmagentConfig = pkgs.writeText "vmagent.yml" (
    builtins.toJSON {
      scrape_configs = [
        {
          job_name = "node";
          static_configs = [ { targets = [ "127.0.0.1:9100" ]; } ];
          relabel_configs = [
            {
              target_label = "instance";
              replacement = config.networking.hostName;
            }
            {
              target_label = "cluster";
              replacement = "nishir";
            }
            {
              target_label = "job";
              replacement = "node-exporter";
            }
          ];
        }
        {
          job_name = "comin";
          static_configs = [ { targets = [ "127.0.0.1:4243" ]; } ];
          relabel_configs = [
            {
              target_label = "instance";
              replacement = config.networking.hostName;
            }
            {
              target_label = "cluster";
              replacement = "nishir";
            }
          ];
        }
      ];
    }
  );
in
{
  imports = [ ./minimal.nix ];

  nix = {
    extraOptions = ''
      !include ${config.sops.templates.nix-config.path}
    '';
    settings.experimental-features = "flakes nix-command";
  };

  sops = {
    secrets.nix-github-access-token.sopsFile = ../../../secrets/machine.enc.yaml;
    templates.nix-config.content = ''
      extra-access-tokens = github.com=${config.sops.placeholder.nix-github-access-token}
    '';
  };

  services.comin = {
    enable = true;
    # Node exporter listens on localhost only — vmagent scrapes from 127.0.0.1.
    exporter.listen_address = "127.0.0.1";
    grpc.unix_socket_group = "admin";
    remotes = [
      {
        name = "github";
        url = "https://github.com/shikanime-labs/machines.git";
        poller.period = 600;
      }
      {
        name = "forgejo";
        url = "https://forgejo.i.shikanime.studio/shikanime-labs/machines.git";
      }
    ];
  };

  launchd.daemons = {
    node-exporter = {
      command = "${pkgs.prometheus-node-exporter}/bin/node_exporter --web.listen-address=127.0.0.1:9100";
      serviceConfig = {
        Label = "org.nixos.node-exporter";
        RunAtLoad = true;
        KeepAlive = true;
        StandardOutPath = "/var/log/node-exporter.log";
        StandardErrorPath = "/var/log/node-exporter.log";
      };
    };
    vmagent = {
      command = ''
        ${pkgs.victoriametrics}/bin/vmagent \
          -promscrape.config=${vmagentConfig} \
          -remoteWrite.url=https://metrics.i.shikanime.studio/insert/0/prometheus \
          -remoteWrite.tmpDataPath=/var/lib/vmagent
      '';
      serviceConfig = {
        Label = "org.nixos.vmagent";
        RunAtLoad = true;
        KeepAlive = true;
        StandardOutPath = "/var/log/vmagent.log";
        StandardErrorPath = "/var/log/vmagent.log";
      };
    };
  };

  # home-manager activates before sops-nix installs the secrets, and Hermes
  # copies the rendered templates during that activation. Install them first.
  system.activationScripts.postActivation.text = mkBefore config.launchd.daemons.sops-install-secrets.command;
}
