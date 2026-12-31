{ inputs }:

{
  config,
  lib,
  pkgs,
  ...
}:

let
  cominConfig = import "${inputs.comin}/nix/comin-config.nix" { inherit config lib pkgs; };
in
{
  imports = [ "${inputs.comin}/nix/module-options.nix" ];
  environment = {
    etc."comin.yaml".source = cominConfig.cominConfigYaml;
    systemPackages = [ config.services.comin.package ];
  };
  launchd.daemons.comin = {
    command = "/nix/var/nix/profiles/system/sw/bin/comin run --config /nix/var/nix/profiles/system/etc/comin.yaml";
    serviceConfig = {
      EnvironmentVariables.PATH = "/nix/var/nix/profiles/system/sw/bin:/usr/bin:/bin";
      KeepAlive = true;
      Label = "com.github.nlewo.comin";
      RunAtLoad = true;
      StandardErrorPath = "/var/log/comin.log";
      StandardOutPath = "/var/log/comin.log";
    };
  };
  services.comin.postDeploymentCommand = pkgs.writeShellScript "restart-comin" ''
    if [[ "$COMIN_STATUS" == done ]]; then
      /bin/launchctl kickstart -k system/com.github.nlewo.comin
    fi
  '';
}
