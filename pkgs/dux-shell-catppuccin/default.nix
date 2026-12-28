{
  accent,
  jq,
  librsvg,
  palette,
  runCommand,
  writeText,
}:

let
  session = writeText "session.json" (
    builtins.toJSON {
      isLightMode = true;
      perModeWallpaper = true;
      wallpaperPath = "@out@/wallpapers/latte/${wallpaper}.png";
      wallpaperPathDark = "@out@/wallpapers/frappe/${wallpaper}.png";
      wallpaperPathLight = "@out@/wallpapers/latte/${wallpaper}.png";
    }
  );
  settings = writeText "settings.json" (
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
      customThemeFile = "@out@/theme.json";
      enableFprint = true;
      fixedRadius = 0;
      fontFamily = "Fira Code";
      interfaceStyle = "classic";
      lockBeforeSuspend = true;
      monoFontFamily = "Fira Code";
      radiusMode = "fixed";
    }
  );
  theme = writeText "theme.jq" ''
    def mode: .colors | map_values(.hex) | {
      background: .base,
      backgroundText: .text,
      error: .red,
      errorText: .base,
      info: .blue,
      name: "Catppuccin",
      onPrimaryContainer: .[$accent],
      onSecondaryContainer: .text,
      onTertiaryContainer: .pink,
      outline: .overlay0,
      outlineVariant: .surface1,
      primary: .[$accent],
      primaryText: .base,
      secondary: .lavender,
      secondaryContainer: .surface0,
      softPrimaryContainer: .surface0,
      success: .green,
      surface: .base,
      surfaceContainer: .mantle,
      surfaceContainerHigh: .surface0,
      surfaceContainerHighest: .surface1,
      surfaceContainerLow: .mantle,
      surfaceContainerLowest: .crust,
      surfaceText: .text,
      surfaceTint: .[$accent],
      surfaceVariant: .surface0,
      surfaceVariantText: .subtext0,
      tertiary: .pink,
      tertiaryContainer: .surface0,
      warning: .peach
    };
    { dark: .frappe | mode, id: "catppuccin", light: .latte | mode, name: "Catppuccin" }
  '';
  wallpaper =
    {
      green = "mobius";
      peach = "holo";
      red = "kurumi";
    }
    .${accent};
in
runCommand "dux-shell-catppuccin"
  {
    nativeBuildInputs = [
      jq
      librsvg
    ];
  }
  ''
    mkdir -p $out/wallpapers/{frappe,latte}
    substitute ${session} $out/session.json --subst-var out
    substitute ${settings} $out/settings.json --subst-var out
    jq --arg accent ${accent} --from-file ${theme} ${palette}/palette.json > $out/theme.json
    export flavor
    for flavor in frappe latte; do
      for character in holo:peach kurumi:red mobius:green; do
        jq --raw-output --arg accent ''${character#*:} \
          '.[$ENV.flavor].colors | (to_entries[] | "s/@\(.key)@/\(.value.hex)/g"), "s/@accent@/\(.[$accent].hex)/g"' \
          ${palette}/palette.json > colors.sed
        sed --file colors.sed ${./wallpapers}/''${character%:*}.svg \
          | rsvg-convert --output $out/wallpapers/$flavor/''${character%:*}.png
      done
    done
  ''
