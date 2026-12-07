{ lib, ... }:

let
  # Keys are named in Hyprland's xkb names. SUPER is the modifier, as in niri.
  dirs = {
    left = "left";
    down = "down";
    up = "up";
    right = "right";
    h = "left";
    j = "down";
    k = "up";
    l = "right";
  };

  # Focus and move in a direction. CTRL moves the window, SHIFT moves it and follows.
  navBinds = lib.concatMapStringsSep "\n" (key: ''
    hl.bind("SUPER + ${key}", hl.dsp.focus { direction = "${dirs.${key}}" })
    hl.bind("SUPER + CTRL + ${key}", hl.dsp.window.move { direction = "${dirs.${key}}" })
    hl.bind("SUPER + SHIFT + ${key}", hl.dsp.window.move { direction = "${dirs.${key}}", follow = true })
  '') (builtins.attrNames dirs);

  # Number keys pick a workspace; with CTRL the window goes there and follows.
  wsBinds = lib.concatMapStringsSep "\n" (n: ''
    hl.bind("SUPER + ${toString n}", hl.dsp.focus { workspace = "${toString n}" })
    hl.bind("SUPER + CTRL + ${toString n}", hl.dsp.window.move { workspace = "${toString n}", follow = true })
  '') (lib.range 1 9);

  # Media and brightness keys work while the screen is locked.
  media = {
    "XF86AudioRaiseVolume" = "wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+";
    "XF86AudioLowerVolume" = "wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%-";
    "XF86AudioMute" = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
    "XF86AudioMicMute" = "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
    "XF86AudioPlay" = "playerctl play-pause";
    "XF86AudioStop" = "playerctl stop";
    "XF86AudioPrev" = "playerctl previous";
    "XF86AudioNext" = "playerctl next";
    "XF86MonBrightnessUp" = "brightnessctl set +5%";
    "XF86MonBrightnessDown" = "brightnessctl set 5%-";
  };
  mediaBinds = lib.concatMapStringsSep "\n" (key: ''
    hl.bind("${key}", hl.dsp.exec_cmd("${media.${key}}"), { locked = true })
  '') (builtins.attrNames media);

  # Monitors sit in a direction from the focused one.
  monitorBinds =
    lib.concatMapStringsSep "\n"
      (key: ''
        hl.bind("SUPER + ALT + ${key}", hl.dsp.focus { monitor = "${dirs.${key}}" })
      '')
      [
        "left"
        "down"
        "up"
        "right"
      ];
in
{
  imports = [ ./graphical.nix ];

  wayland.windowManager.hyprland = {
    enable = true;
    # stateVersion 26.05 falls on the legacy hyprlang default; 0.57 reads Lua.
    configType = "lua";
    systemd.enable = true;
    xwayland.enable = true;

    settings.config = {
      input = {
        kb_layout = "us,us,fr";
        kb_variant = "colemak,,";
        # Right-Win toggles the group; Super+Space is the Vicinae launcher.
        kb_options = "grp:rwin_toggle,grp_led:scroll";
      };
      decoration.rounding = 20;
    };

    extraLuaFiles.bindings = ''
      hl.bind("SUPER + T", hl.dsp.exec_cmd("ghostty"))
      hl.bind("SUPER + SPACE", hl.dsp.exec_cmd("vicinae toggle"))
      hl.bind("SUPER + ALT + L", hl.dsp.exec_cmd("hyprlock"))
      hl.bind("SUPER + Q", hl.dsp.window.close())
      hl.bind("SUPER + SHIFT + Q", hl.dsp.exit())
      hl.bind("SUPER + F", hl.dsp.window.fullscreen())
      hl.bind("SUPER + V", hl.dsp.window.float())
      hl.bind("SUPER + R", hl.dsp.window.resize())
      hl.bind("SUPER + SHIFT + MINUS", hl.dsp.window.resize { x = -80, y = -80, relative = true })
      hl.bind("SUPER + SHIFT + EQUAL", hl.dsp.window.resize { x = 80, y = 80, relative = true })

      ${navBinds}

      ${wsBinds}

      ${mediaBinds}

      ${monitorBinds}
    '';
  };

  services.hyprpolkitagent.enable = true;
}
