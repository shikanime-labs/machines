{ config, lib, ... }:

let
  shell = config.programs.quickshell.illogical-impulse;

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

  arrows = [
    "left"
    "down"
    "up"
    "right"
  ];

  # Focus and move in a direction. CTRL moves the window, SHIFT walks the monitors.
  navBinds = lib.concatMapStringsSep "\n" (key: ''
    hl.bind("SUPER + ${key}", hl.dsp.focus { direction = "${dirs.${key}}" })
    hl.bind("SUPER + CTRL + ${key}", hl.dsp.window.move { direction = "${dirs.${key}}" })
    hl.bind("SUPER + SHIFT + ${key}", hl.dsp.focus { monitor = "${dirs.${key}}" })
  '') (builtins.attrNames dirs);

  # Number keys pick a workspace; CTRL moves the window there and follows, SHIFT sends it alone.
  wsBinds = lib.concatMapStringsSep "\n" (n: ''
    hl.bind("SUPER + ${toString n}", hl.dsp.focus { workspace = "${toString n}" })
    hl.bind("SUPER + CTRL + ${toString n}", hl.dsp.window.move { workspace = "${toString n}", follow = true })
    hl.bind("SUPER + SHIFT + ${toString n}", hl.dsp.window.move { workspace = "${toString n}", follow = false })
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
  monitorBinds = lib.concatMapStringsSep "\n" (key: ''
    hl.bind("SUPER + ALT + ${key}", hl.dsp.focus { monitor = "${dirs.${key}}" })
  '') arrows;

  # Page and U/I step through the workspaces with the same modifiers as the number keys; SHIFT takes the whole workspace along.
  steps = {
    Page_Down = "r+1";
    U = "r+1";
    Page_Up = "r-1";
    I = "r-1";
  };
  stepBinds = lib.concatMapStringsSep "\n" (key: ''
    hl.bind("SUPER + ${key}", hl.dsp.focus { workspace = "${steps.${key}}" })
    hl.bind("SUPER + CTRL + ${key}", hl.dsp.window.move { workspace = "${steps.${key}}", follow = true })
    hl.bind("SUPER + SHIFT + ${key}", function() move_workspace("${steps.${key}}") end)
  '') (builtins.attrNames steps);

  moveMonitorBinds = lib.concatMapStringsSep "\n" (key: ''
    hl.bind("SUPER + SHIFT + CTRL + ${key}", hl.dsp.window.move { monitor = "${dirs.${key}}", follow = false })
  '') (builtins.attrNames dirs);

  # Super plus the wheel steps workspaces, or focuses and moves neighbours like the direction keys.
  wheelBinds = ''
    hl.bind("SUPER + mouse_down", hl.dsp.focus { workspace = "r+1" })
    hl.bind("SUPER + mouse_up", hl.dsp.focus { workspace = "r-1" })
    hl.bind("SUPER + CTRL + mouse_down", hl.dsp.window.move { workspace = "r+1", follow = true })
    hl.bind("SUPER + CTRL + mouse_up", hl.dsp.window.move { workspace = "r-1", follow = true })
    hl.bind("SUPER + mouse_right", hl.dsp.focus { direction = "right" })
    hl.bind("SUPER + mouse_left", hl.dsp.focus { direction = "left" })
    hl.bind("SUPER + CTRL + mouse_right", hl.dsp.window.move { direction = "right" })
    hl.bind("SUPER + CTRL + mouse_left", hl.dsp.window.move { direction = "left" })
    hl.bind("SUPER + SHIFT + mouse_down", hl.dsp.focus { direction = "right" })
    hl.bind("SUPER + SHIFT + mouse_up", hl.dsp.focus { direction = "left" })
    hl.bind("SUPER + CTRL + SHIFT + mouse_down", hl.dsp.window.move { direction = "right" })
    hl.bind("SUPER + CTRL + SHIFT + mouse_up", hl.dsp.window.move { direction = "left" })
  '';
in
{
  imports = [
    ./graphical.nix
    ./quickshell.nix
  ];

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
      local function move_workspace(target)
        local ws = hl.get_active_workspace()
        if not ws then
          return
        end
        for _, w in ipairs(ws:get_windows()) do
          if w.mapped then
            hl.dispatch(hl.dsp.window.move { window = w, workspace = target, follow = false })
          end
        end
        hl.dispatch(hl.dsp.focus { workspace = target })
      end

      hl.bind("SUPER + T", hl.dsp.exec_cmd("ghostty"))
      ${lib.optionalString (!shell.enable) ''
        hl.bind("SUPER + D", hl.dsp.exec_cmd("fuzzel"))
        hl.bind("SUPER + SPACE", hl.dsp.exec_cmd("vicinae toggle"))
      ''}
      hl.bind("SUPER + ALT + L", hl.dsp.exec_cmd("hyprlock"))
      hl.bind("SUPER + Q", hl.dsp.window.close())
      hl.bind("SUPER + SHIFT + Q", hl.dsp.exit())
      hl.bind("SUPER + SHIFT + E", hl.dsp.exit())
      hl.bind("CTRL + ALT + Delete", hl.dsp.exit())
      hl.bind("SUPER + F", hl.dsp.window.fullscreen { mode = "maximized" })
      hl.bind("SUPER + M", hl.dsp.window.fullscreen { mode = "maximized" })
      hl.bind("SUPER + SHIFT + F", hl.dsp.window.fullscreen { mode = "fullscreen" })
      hl.bind("SUPER + C", hl.dsp.window.center())
      hl.bind("ALT + TAB", hl.dsp.window.cycle_next())
      hl.bind("SUPER + V", hl.dsp.window.float())
      hl.bind("SUPER + SHIFT + V", function()
        local w = hl.get_active_window()
        hl.dispatch(hl.dsp.focus { window = w and w.floating and "tiled" or "floating" })
      end)
      hl.bind("SUPER + R", hl.dsp.window.resize())
      hl.bind("SUPER + MINUS", hl.dsp.window.resize { x = -80, y = 0, relative = true })
      hl.bind("SUPER + EQUAL", hl.dsp.window.resize { x = 80, y = 0, relative = true })
      hl.bind("SUPER + SHIFT + MINUS", hl.dsp.window.resize { x = -80, y = -80, relative = true })
      hl.bind("SUPER + SHIFT + EQUAL", hl.dsp.window.resize { x = 80, y = 80, relative = true })

      hl.bind("Print", hl.dsp.exec_cmd('grim -g "$(slurp)" - | swappy -f -'))
      hl.bind("CTRL + Print", hl.dsp.exec_cmd("grim - | swappy -f -"))
      hl.bind("ALT + Print", function()
        local w = hl.get_active_window()
        if w then
          hl.exec_cmd(("grim -g '%d,%d %dx%d' - | swappy -f -'"):format(w.at.x, w.at.y, w.size.x, w.size.y))
        end
      end)

      ${navBinds}

      ${wsBinds}

      ${mediaBinds}

      ${monitorBinds}

      ${stepBinds}

      ${moveMonitorBinds}

      ${wheelBinds}

      hl.bind("SUPER + SHIFT + P", hl.dsp.dpms { action = "off" })
    '';
    extraLuaFiles.rules = ''
      hl.window_rule {
        name = "pip",
        match = { class = "^firefox$", title = "^Picture-in-Picture$" },
        float = true,
      }
    '';
  };

  services.hyprpolkitagent.enable = true;
}
