{
  config,
  lib,
  pkgs,
  dots-hyprland,
  rounded-polygon-qmljs,
  ...
}:

let
  cfg = config.programs.quickshell.illogical-impulse;
  configName = "ii";

  pythonEnv = pkgs.python3.withPackages (ps: [
    ps.pillow
    ps.materialyoucolor
  ]);

  shell = pkgs.runCommand "quickshell-${configName}" { } ''
    cp -r ${dots-hyprland}/dots/.config/quickshell/${configName} $out
    chmod -R u+w $out
    rm -rf $out/modules/common/widgets/shapes
    ln -s ${rounded-polygon-qmljs} $out/modules/common/widgets/shapes
    substituteInPlace $out/scripts/colors/switchwall.sh \
      --replace-fail 'python3 "$SCRIPT_DIR/generate_colors_material.py"' '${pythonEnv}/bin/python3 "$SCRIPT_DIR/generate_colors_material.py"'
    ${lib.optionalString (cfg.wallpaper != null) ''
      rm $out/assets/images/default_wallpaper.png
      ln -s ${cfg.wallpaper} $out/assets/images/default_wallpaper.png
    ''}
  '';

  runtimeEnv = pkgs.buildEnv {
    name = "quickshell-${configName}-runtime";
    paths = with pkgs; [
      matugen
      jq
      bc
      cliphist
      wl-clipboard
      libnotify
      playerctl
      brightnessctl
      ddcutil
    ];
  };

  qtEnv = with pkgs; [
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qt5compat
    qt6.qtpositioning
    qt6.qtsvg
    qt6.qtimageformats
    qt6.qtwayland
    kdePackages.kirigami.unwrapped
    kdePackages.qqc2-desktop-style
    kdePackages.syntax-highlighting
  ];

  qtQmlPath = lib.makeSearchPathOutput "out" pkgs.qt6.qtbase.qtQmlPrefix qtEnv;
  qtPluginPath = lib.makeSearchPathOutput "out" pkgs.qt6.qtbase.qtPluginPrefix qtEnv;

  qs =
    pkgs.runCommand "qs-${configName}"
      {
        nativeBuildInputs = [ pkgs.makeWrapper ];
        meta.mainProgram = "qs";
      }
      ''
        test -x ${pkgs.quickshell}/bin/.quickshell-wrapped
        mkdir -p $out/bin
        makeWrapper ${pkgs.quickshell}/bin/.quickshell-wrapped $out/bin/qs \
          --set QML_IMPORT_PATH ${qtQmlPath} \
          --set QML2_IMPORT_PATH ${qtQmlPath} \
          --set QT_PLUGIN_PATH ${qtPluginPath} \
          --prefix PATH : ${runtimeEnv}/bin
      '';

  ipc = "qs -c ${configName} ipc call";
in
{
  options.programs.quickshell.illogical-impulse = {
    enable = lib.mkEnableOption "the dots-hyprland quickshell shell";

    wallpaper = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = "Wallpaper applied on the first session.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.vicinae.enable = false;
    programs.waybar.enable = false;
    services.mako.enable = false;

    catppuccin = {
      waybar.enable = false;
      mako.enable = false;
      vicinae.enable = false;
    };

    programs.quickshell = {
      enable = true;
      package = qs;
      configs.${configName} = "${shell}";
      activeConfig = configName;
      systemd.enable = true;
    };

    xdg.configFile = {
      "matugen/config.toml".text = ''
        [config]
        version_check = false

        [templates.m3colors]
        input_path = '~/.config/matugen/templates/colors.json'
        output_path = '~/.local/state/quickshell/user/generated/colors.json'

        [templates.wallpaper]
        input_path = '~/.config/matugen/templates/wallpaper.txt'
        output_path = '~/.local/state/quickshell/user/generated/wallpaper/path.txt'
      '';
      "matugen/templates".source = "${dots-hyprland}/dots/.config/matugen/templates";
    };

    services.cliphist.enable = true;

    wayland.windowManager.hyprland.extraLuaFiles.quickshell = ''
      local function shell(name)
        return hl.dsp.global("quickshell:" .. name)
      end

      hl.bind("SUPER_L", shell("workspaceNumber"), { ignore_mods = true, transparent = true })
      hl.bind("SUPER_R", shell("workspaceNumber"), { ignore_mods = true, transparent = true })
      hl.bind("SUPER + SUPER_L", hl.dsp.exec_cmd("${ipc} search toggle"), { release = false })
      hl.bind("SUPER + SUPER_R", hl.dsp.exec_cmd("${ipc} search toggle"), { release = true })
      hl.bind("SUPER + D", hl.dsp.exec_cmd("${ipc} search toggle"))
      hl.bind("SUPER + SPACE", hl.dsp.exec_cmd("${ipc} search toggle"))
      hl.bind("SUPER + Tab", shell("overviewWorkspacesToggle"))
      hl.bind("SUPER + Period", shell("overviewEmojiToggle"))
      hl.bind("SUPER + A", shell("sidebarLeftToggle"))
      hl.bind("SUPER + ALT + A", shell("sidebarLeftToggleDetach"))
      hl.bind("SUPER + B", shell("sidebarLeftToggle"))
      hl.bind("SUPER + O", shell("sidebarLeftToggle"))
      hl.bind("SUPER + N", shell("sidebarRightToggle"))
      hl.bind("SUPER + Slash", shell("cheatsheetToggle"))
      hl.bind("SUPER + G", shell("overlayToggle"))
      hl.bind("CTRL + SUPER + T", shell("wallpaperSelectorToggle"))
      hl.bind("CTRL + SUPER + SHIFT + D", shell("toggleLightDark"))
      hl.bind("CTRL + SUPER + P", shell("panelFamilyCycle"))
      hl.bind("CTRL + SUPER + R", hl.dsp.exec_cmd("systemctl --user restart quickshell.service"))

      -- Quickshell
      -- Quickshell: illogical-impulse
      hl.layer_rule({ match = { namespace = "quickshell:.*" }, blur_popups = true})
      hl.layer_rule({ match = { namespace = "quickshell:.*" }, blur = true})
      hl.layer_rule({ match = { namespace = "quickshell:.*" }, ignore_alpha = 0.79})
      hl.layer_rule({ match = { namespace = "quickshell:background" }, blur = false})
      hl.layer_rule({ match = { namespace = "quickshell:bar" }, animation = "slide"})
      hl.layer_rule({ match = { namespace = "quickshell:actionCenter" }, no_anim = true})
      hl.layer_rule({ match = { namespace = "quickshell:cheatsheet" }, animation = "slide bottom"})
      hl.layer_rule({ match = { namespace = "quickshell:dock" }, animation = "slide bottom"})
      hl.layer_rule({ match = { namespace = "quickshell:screenCorners" }, animation = "popin 120%"})
      hl.layer_rule({ match = { namespace = "quickshell:lockWindowPusher" }, no_anim = true})
      hl.layer_rule({ match = { namespace = "quickshell:notificationPopup" }, animation = "fade"})
      hl.layer_rule({ match = { namespace = "quickshell:overlay" }, no_anim = true})
      hl.layer_rule({ match = { namespace = "quickshell:overlay" }, ignore_alpha = 1})
      hl.layer_rule({ match = { namespace = "quickshell:overview" }, no_anim = true})
      hl.layer_rule({ match = { namespace = "quickshell:osk" }, animation = "slide bottom"})
      hl.layer_rule({ match = { namespace = "quickshell:polkit" }, no_anim = true})
      hl.layer_rule({ match = { namespace = "quickshell:popup" }, xray = false}) -- No weird color for bar tooltips (this in theory should suffice)
      hl.layer_rule({ match = { namespace = "quickshell:popup" }, ignore_alpha = 1}) -- No weird color for bar tooltips (but somehow this is necessary)
      hl.layer_rule({ match = { namespace = "quickshell:mediaControls" }, ignore_alpha = 1}) -- Same as above
      hl.layer_rule({ match = { namespace = "quickshell:reloadPopup" }, animation = "slide"})
      hl.layer_rule({ match = { namespace = "quickshell:regionSelector" }, no_anim = true})
      hl.layer_rule({ match = { namespace = "quickshell:screenshot" }, no_anim = true})
      hl.layer_rule({ match = { namespace = "quickshell:session" }, blur = true})
      hl.layer_rule({ match = { namespace = "quickshell:session" }, no_anim = true})
      hl.layer_rule({ match = { namespace = "quickshell:session" }, ignore_alpha = 0})
      hl.layer_rule({ match = { namespace = "quickshell:sidebarRight" }, animation = "slide right"})
      hl.layer_rule({ match = { namespace = "quickshell:sidebarLeft" }, animation = "slide left"})
      hl.layer_rule({ match = { namespace = "quickshell:verticalBar" }, animation = "slide"})
      hl.layer_rule({ match = { namespace = "quickshell:osk" }, order = -1})
      -- Quickshell: waffles
      hl.layer_rule({ match = { namespace = "quickshell:wallpaperSelector" }, animation = "slide top"})
      hl.layer_rule({ match = { namespace = "quickshell:wNotificationCenter" }, no_anim = true})
      hl.layer_rule({ match = { namespace = "quickshell:wOnScreenDisplay" }, no_anim = true})
      hl.layer_rule({ match = { namespace = "quickshell:wStartMenu" }, no_anim = true})
      hl.layer_rule({ match = { namespace = "quickshell:wTaskView" }, ignore_alpha = 0})
      hl.layer_rule({ match = { namespace = "quickshell:wTaskView" }, no_anim = true})
    '';
  };
}
