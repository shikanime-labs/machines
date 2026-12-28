{
  config,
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
  systemd.user.tmpfiles.rules = [
    "f ${config.xdg.dataHome}/flatpak/overrides/global - - - - [Context]\\nfilesystems=/nix/store:ro;xdg-config/gtk-3.0:ro;xdg-config/gtk-4.0:ro;\\n"
  ];
  xdg.configFile."obs-studio/themes".source = config.catppuccin.sources.obs;
}
