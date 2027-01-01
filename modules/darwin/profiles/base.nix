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
          relabel_configs = [
            {
              replacement = config.networking.hostName;
              target_label = "instance";
            }
            {
              replacement = "nishir";
              target_label = "cluster";
            }
            {
              replacement = "node-exporter";
              target_label = "job";
            }
          ];
          static_configs = [ { targets = [ "127.0.0.1:9100" ]; } ];
        }
        {
          job_name = "comin";
          relabel_configs = [
            {
              replacement = config.networking.hostName;
              target_label = "instance";
            }
            {
              replacement = "nishir";
              target_label = "cluster";
            }
          ];
          static_configs = [ { targets = [ "127.0.0.1:4243" ]; } ];
        }
      ];
    }
  );
in
{
  imports = [ ./minimal.nix ];
  launchd.daemons = {
    node-exporter = {
      command = "${pkgs.prometheus-node-exporter}/bin/node_exporter --web.listen-address=127.0.0.1:9100";
      serviceConfig = {
        KeepAlive = true;
        Label = "org.nixos.node-exporter";
        RunAtLoad = true;
        StandardErrorPath = "/var/log/node-exporter.log";
        StandardOutPath = "/var/log/node-exporter.log";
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
        KeepAlive = true;
        Label = "org.nixos.vmagent";
        RunAtLoad = true;
        StandardErrorPath = "/var/log/vmagent.log";
        StandardOutPath = "/var/log/vmagent.log";
      };
    };
  };
  nix = {
    extraOptions = ''
      !include ${config.sops.templates.nix-config.path}
    '';
    settings = {
      experimental-features = "flakes nix-command";
      substituters = [
        "https://shikanime-labs.cachix.org"
        "https://nix-community.cachix.org"
      ];
      trusted-public-keys = [
        "shikanime-labs.cachix.org-1:ZaVsINKHNJYGzOvNLqwQn3siqkGiFmHyZB5ywqUqpcU="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      ];
    };
  };
  services.comin = {
    enable = true;
    # Node exporter listens on localhost only — vmagent scrapes from 127.0.0.1.
    exporter.listen_address = "127.0.0.1";
    grpc.unix_socket_group = "admin";
    remotes = [
      {
        branches = {
          main.name = "release-unstable";
          testing.name = "";
        };
        name = "github";
        poller.period = 600;
        url = "https://github.com/shikanime-labs/machines.git";
      }
      {
        branches = {
          main.name = "release-unstable";
          testing.name = "";
        };
        name = "forgejo";
        url = "https://forgejo.i.shikanime.studio/shikanime-labs/machines.git";
      }
    ];
  };
  sops = {
    secrets.nix-github-access-token.sopsFile = ../../../secrets/shared/machine.enc.yaml;
    templates.nix-config.content = ''
      extra-access-tokens = github.com=${config.sops.placeholder.nix-github-access-token}
    '';
  };
  system.activationScripts = {
    # home-manager activates before sops-nix installs the secrets, and Hermes
    # copies the rendered templates during that activation. Install them first.
    postActivation.text = mkBefore config.launchd.daemons.sops-install-secrets.command;
    preActivation.text = ''
      if [[ "$(/bin/ps -o comm= -p "$PPID")" == *comin* ]]; then
        set -m
        "$systemConfig/activate" > /var/log/comin-activation.log 2>&1 &
        wait "$!"
        exit
      fi
    '';
  };
}
