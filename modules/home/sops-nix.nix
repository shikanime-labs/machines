{
  config,
  lib,
  pkgs,
  ...
}:

let
  systemctl =
    ''env XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"''
    + " ${config.systemd.user.systemctlPath}";
in
{
  home.activation.restartSopsNix =
    lib.mkIf (pkgs.stdenv.hostPlatform.isLinux && config.sops.secrets != { })
      (
        lib.hm.dag.entryAfter [ "linkGeneration" "reloadSystemd" "sops-nix" ] ''
          systemdStatus=$(${systemctl} --user is-system-running 2>&1 || true)

          case $systemdStatus in
            initializing|starting|running|degraded)
              run ${systemctl} --user daemon-reload
              run ${systemctl} --user restart sops-nix
              ;;
            *)
              echo "User systemd daemon not reachable ($systemdStatus). Skipping the sops-nix restart."
              ;;
          esac

          unset systemdStatus
        ''
      );
}
