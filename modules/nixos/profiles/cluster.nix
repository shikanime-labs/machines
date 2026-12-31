{ lib, pkgs, ... }:

with lib;

let
  tailscale-serve-sync = pkgs.writeShellScript "tailscale-serve-sync" ''
    set -euo pipefail
    port=$1
    while true; do
      name=$(${getExe pkgs.tailscale} status --self --json | grep -m1 '"DNSName"' | cut -d'"' -f4 || true)
      name="''${name%.}"
      if [ -n "$name" ] && ! ${getExe pkgs.tailscale} serve status | grep "^https://$name:$port " >/dev/null; then
        ${getExe pkgs.tailscale} serve --yes --bg --https="$port" http://127.0.0.1:$port
      fi
      sleep 60
    done
  '';
in
{
  imports = [
    ./longhorn.nix
    ./machine.nix
    ./monitoring.nix
    ./rke2.nix
    ../users/commander.nix
  ];
  networking.firewall.allowedTCPPorts =
    let
      hermesA2aPort = 9900;
      hermesApiPort = 8642;
    in
    [
      hermesApiPort
      hermesA2aPort
    ];
  systemd.services = {
    tailscale-serve-a2a = {
      after = [
        "tailscaled.service"
        "tailscale-serve.service"
      ];
      description = "Expose Hermes A2A agent via Tailscale serve";
      serviceConfig = {
        ExecStart = "${tailscale-serve-sync} 9900";
        ExecStartPre = "+${getExe pkgs.tailscale} wait";
        Restart = "on-failure";
        RestartSec = "5s";
      };
      wantedBy = [ "multi-user.target" ];
      wants = [ "tailscaled.service" ];
    };
    tailscale-serve-api = {
      after = [
        "tailscaled.service"
        "tailscale-serve.service"
      ];
      description = "Expose Hermes api_server via Tailscale serve";
      serviceConfig = {
        ExecStart = "${tailscale-serve-sync} 8642";
        ExecStartPre = "+${getExe pkgs.tailscale} wait";
        Restart = "on-failure";
        RestartSec = "5s";
      };
      wantedBy = [ "multi-user.target" ];
      wants = [ "tailscaled.service" ];
    };
  };
}
