{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  hostPrograms = pkgs.linkFarm "longhorn-host-programs" {
    cryptsetup = getExe pkgs.cryptsetup;
    dmsetup = getExe' pkgs.lvm2 "dmsetup";
    fstrim = getExe' pkgs.util-linux "fstrim";
    iscsiadm = getExe' config.services.openiscsi.package "iscsiadm";
    mount = "${config.security.wrapperDir}/mount";
    umount = "${config.security.wrapperDir}/umount";
  };
in
{
  boot = {
    kernelModules = [
      "dm_crypt"
      "iscsi_tcp"
    ];
    supportedFilesystems = [ "nfs" ];
  };
  environment.systemPackages = with pkgs; [
    cryptsetup
    lvm2
    nfs-utils
    openiscsi
  ];
  services = {
    openiscsi = {
      enable = true;
      name = "iqn.2026-06.io.shikanime:${config.networking.hostName}";
    };
    rke2.nodeLabel = mkAfter [ "node.longhorn.io/create-default-disk=config" ];
  };
  systemd.tmpfiles.rules = [ "L+ /usr/local/bin - - - - ${hostPrograms}" ];
}
