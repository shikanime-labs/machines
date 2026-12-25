{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  tailscale-serve-wait = pkgs.writeShellScript "tailscale-serve-wait" ''
    until ${getExe pkgs.tailscale} status --json 2>/dev/null | grep -q '"BackendState": *"Running"'; do
      sleep 1
    done
  '';

  tailscale-serve-sync = pkgs.writeShellScript "tailscale-serve-sync" ''
    set -euo pipefail
    port=$1
    while true; do
      name=$(${getExe pkgs.tailscale} status --self --json | grep -m1 '"DNSName"' | cut -d'"' -f4 || true)
      name="''${name%.}"
      if [ -n "$name" ] && ! ${getExe pkgs.tailscale} serve status | grep -q "^https://$name:$port "; then
        ${getExe pkgs.tailscale} serve --yes --bg --https="$port" http://127.0.0.1:$port
      fi
      sleep 60
    done
  '';
in
{
  imports = [ ./machine.nix ];

  # Headless server auth: bring Tailscale up unattended with a node auth key.
  # Workstations intentionally do NOT import this profile — they fall back to a
  # human-run `tailscale up` at the console/GUI instead of an automated token.
  services.tailscale.authKeyFile = config.sops.secrets.tailscale-authkey.path;

  sops.secrets.tailscale-authkey.restartUnits = [ "tailscaled-autoconnect.service" ];

  systemd.services = {
    tailscale-serve-a2a = {
      after = [
        "tailscaled.service"
        "tailscale-serve.service"
      ];
      description = "Expose Hermes A2A agent via Tailscale serve";
      serviceConfig = {
        ExecStart = "${tailscale-serve-sync} 9900";
        ExecStartPre = "+${tailscale-serve-wait}";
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
        ExecStartPre = "+${tailscale-serve-wait}";
        Restart = "on-failure";
        RestartSec = "5s";
      };
      wantedBy = [ "multi-user.target" ];
      wants = [ "tailscaled.service" ];
    };
  };
}
