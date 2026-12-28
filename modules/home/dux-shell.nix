{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  group = osConfig.users.users.${username}.group;
  mkTheme =
    flavor:
    let
      colors = lib.mapAttrs (_: color: color.hex) palette.${flavor}.colors;
      accent = colors.${config.catppuccin.accent};
    in
    {
      background = colors.base;
      backgroundText = colors.text;
      error = colors.red;
      errorText = colors.base;
      info = colors.blue;
      name = "Catppuccin";
      onPrimaryContainer = accent;
      onSecondaryContainer = colors.text;
      onTertiaryContainer = colors.pink;
      outline = colors.overlay0;
      outlineVariant = colors.surface1;
      primary = accent;
      primaryText = colors.base;
      secondary = colors.lavender;
      secondaryContainer = colors.surface0;
      softPrimaryContainer = colors.surface0;
      success = colors.green;
      surface = colors.base;
      surfaceContainer = colors.mantle;
      surfaceContainerHigh = colors.surface0;
      surfaceContainerHighest = colors.surface1;
      surfaceContainerLow = colors.mantle;
      surfaceContainerLowest = colors.crust;
      surfaceText = colors.text;
      surfaceTint = accent;
      surfaceVariant = colors.surface0;
      surfaceVariantText = colors.subtext0;
      tertiary = colors.pink;
      tertiaryContainer = colors.surface0;
      warning = colors.peach;
    };
  palette = lib.importJSON "${config.catppuccin.sources.palette}/palette.json";
  session = pkgs.writeText "session.json" (
    builtins.toJSON {
      isLightMode = true;
      perModeWallpaper = true;
      wallpaperPath = "${config.xdg.dataHome}/wallpapers/light.svg";
      wallpaperPathDark = "${config.xdg.dataHome}/wallpapers/dark.svg";
      wallpaperPathLight = "${config.xdg.dataHome}/wallpapers/light.svg";
    }
  );
  settings = pkgs.writeText "settings.json" (
    builtins.toJSON {
      acLockTimeout = 300;
      acMonitorTimeout = 600;
      barConfigs = [
        {
          attachToScreenEdge = true;
          bottomGap = 0;
          centerWidgets = [ "clock" ];
          enabled = true;
          id = "default";
          innerPadding = 0;
          leftWidgets = [
            {
              id = "workspaceSwitcher";
              showWorkspaceIndex = true;
              workspaceIndicatorStyle = "cards";
            }
            {
              focusedWindowShowIcon = false;
              id = "focusedWindow";
            }
          ];
          name = "Main Bar";
          position = 0;
          rightWidgets = [
            "systemTray"
            "cpuTemp"
            "memUsage"
            "battery"
            "controlCenterButton"
            "notificationButton"
          ];
          screenPreferences = [ "all" ];
          spacing = 0;
          squareCorners = true;
          visible = true;
          widgetFollowInterfaceStyle = false;
          widgetStyle = "flat";
          widgetTransparency = 0;
        }
      ];
      batteryLockTimeout = 300;
      batteryMonitorTimeout = 600;
      currentThemeCategory = "custom";
      currentThemeName = "custom";
      customThemeFile = "${config.xdg.configHome}/dms/theme.json";
      enableFprint = true;
      fixedRadius = 0;
      fontFamily = "Fira Code";
      interfaceStyle = "classic";
      lockBeforeSuspend = true;
      monoFontFamily = "Fira Code";
      radiusMode = "fixed";
    }
  );
  username = config.home.username;
in
{
  systemd.user.tmpfiles.rules = [
    "C ${config.xdg.configHome}/dms/settings.json 0600 ${username} ${group} - ${settings}"
    "C %S/dms/session.json 0600 ${username} ${group} - ${session}"
  ];
  xdg = {
    configFile = {
      "dms/.changelog-${lib.versions.majorMinor osConfig.programs.dux-shell.package.version}".text = "";
      "dms/theme.json".text = builtins.toJSON {
        dark = mkTheme "frappe";
        id = "catppuccin";
        light = mkTheme "latte";
        name = "Catppuccin";
      };
    };
    dataFile = {
      "wallpapers/dark.svg".source = ../../wallpapers + "/${config.catppuccin.accent}-dark.svg";
      "wallpapers/light.svg".source = ../../wallpapers + "/${config.catppuccin.accent}-light.svg";
    };
  };
}
