{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:

{
  imports = [
    ./dux-shell.nix
    ./niri.nix
  ];
  catppuccin = {
    accent = osConfig.catppuccin.accent;
    bat.enable = false;
    btop.enable = false;
    cursors.enable = true;
    delta.enable = false;
    nushell.enable = false;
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
  programs = {
    bat.config.theme = "ansi";
    btop.settings.color_theme = "TTY";
    delta.options.syntax-theme = "ansi";
  };
  qt = {
    enable = true;
    platformTheme.name = "kvantum";
    style.name = "kvantum";
  };
  systemd.user.tmpfiles.rules =
    let
      overrides = pkgs.writeText "flatpak-overrides" (
        lib.generators.toINI { } {
          Context.filesystems = lib.concatStringsSep ";" [
            "/nix/store:ro"
            "xdg-config/gtk-3.0:ro"
            "xdg-config/gtk-4.0:ro"
          ];
        }
      );
    in
    [
      "r ${config.xdg.dataHome}/flatpak/overrides/global"
      "C ${config.xdg.dataHome}/flatpak/overrides/global 0600 ${config.home.username} ${
        osConfig.users.users.${config.home.username}.group
      } - ${overrides}"
    ];
  xdg.configFile."obs-studio/themes".source = config.catppuccin.sources.obs;
}
