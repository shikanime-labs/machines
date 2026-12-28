{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  duxCatppuccin = pkgs.callPackage ../../pkgs/dux-shell-catppuccin {
    inherit (config.catppuccin) accent;
    inherit (config.catppuccin.sources) palette;
  };
in
{
  imports = [ ./niri.nix ];
  catppuccin = {
    accent = osConfig.catppuccin.accent;
    cursors.enable = true;
  };
  gtk = {
    enable = true;
    gtk3.extraCss = ''@import url("dank-colors.css");'';
    gtk4.extraCss = ''@import url("dank-colors.css");'';
    theme = {
      name = "adw-gtk3";
      package = pkgs.adw-gtk3;
    };
  };
  home.pointerCursor = {
    enable = true;
    gtk.enable = true;
    size = 24;
  };
  qt = {
    enable = true;
    platformTheme.name = "kvantum";
    style.name = "kvantum";
  };
  systemd.user.tmpfiles.rules = [ "C %S/dms/session.json 0600 - - - ${duxCatppuccin}/session.json" ];
  xdg.configFile = {
    "dms/.changelog-${lib.versions.majorMinor osConfig.programs.dux-shell.package.version}".text = "";
    "dms/settings.json".source = "${duxCatppuccin}/settings.json";
  };
}
