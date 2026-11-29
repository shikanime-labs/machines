{ lib, pkgs, ... }:

let
  # Hyprland 0.57 configures in Lua. Each settings attribute becomes an
  # hl.<name>(...) call; mkLuaInline values are emitted verbatim.
  lua = lib.generators.mkLuaInline;
  # Commands are fixed strings with no quotes, so inline them as Lua literals.
  exec = cmd: lua ''hl.dsp.exec_cmd("${cmd}")'';
  dsp = lua;
  bind = key: action: { _args = [ key action ]; };
in
{
  imports = [ ./graphical.nix ];

  wayland.windowManager.hyprland = {
    enable = true;
    # stateVersion 26.05 falls on the legacy hyprlang default; 0.57 reads Lua.
    configType = "lua";
    systemd.enable = true;
    xwayland.enable = true;

    settings = {
      config = {
        input = {
          kb_layout = "us,us,fr";
          kb_variant = "colemak,,";
          # Right-Win toggles the group; Super+Space is the Vicinae launcher.
          kb_options = "grp:rwin_toggle,grp_led:scroll";
        };
        decoration.rounding = 20;
      };

      bind = [
        (bind "SUPER + T" (exec "ghostty"))
        (bind "SUPER + D" (exec "fuzzel"))
        (bind "SUPER + SPACE" (exec "vicinae toggle"))
        (bind "SUPER + ALT + L" (exec "hyprlock"))
        (bind "ALT + TAB" (dsp ''hl.dsp.window.cycle_next()''))
        (bind "SUPER + Q" (dsp ''hl.dsp.window.close()''))
        (bind "SUPER + F" (dsp ''hl.dsp.window.fullscreen({ mode = "maximized" })''))
        (bind "SUPER + SHIFT + F" (dsp ''hl.dsp.window.fullscreen({ mode = "fullscreen" })''))
        (bind "SUPER + V" (dsp ''hl.dsp.window.float({ action = "toggle" })''))
        (bind "SUPER + SHIFT + E" (dsp ''hl.dsp.exit()''))
        (bind "CTRL + ALT + DELETE" (dsp ''hl.dsp.exit()''))
        (bind "SUPER + LEFT" (dsp ''hl.dsp.focus({ direction = "left" })''))
        (bind "SUPER + CTRL + LEFT" (dsp ''hl.dsp.window.move({ direction = "left" })''))
        (bind "SUPER + DOWN" (dsp ''hl.dsp.focus({ direction = "down" })''))
        (bind "SUPER + CTRL + DOWN" (dsp ''hl.dsp.window.move({ direction = "down" })''))
        (bind "SUPER + UP" (dsp ''hl.dsp.focus({ direction = "up" })''))
        (bind "SUPER + CTRL + UP" (dsp ''hl.dsp.window.move({ direction = "up" })''))
        (bind "SUPER + RIGHT" (dsp ''hl.dsp.focus({ direction = "right" })''))
        (bind "SUPER + CTRL + RIGHT" (dsp ''hl.dsp.window.move({ direction = "right" })''))
        (bind "SUPER + H" (dsp ''hl.dsp.focus({ direction = "left" })''))
        (bind "SUPER + CTRL + H" (dsp ''hl.dsp.window.move({ direction = "left" })''))
        (bind "SUPER + J" (dsp ''hl.dsp.focus({ direction = "down" })''))
        (bind "SUPER + CTRL + J" (dsp ''hl.dsp.window.move({ direction = "down" })''))
        (bind "SUPER + K" (dsp ''hl.dsp.focus({ direction = "up" })''))
        (bind "SUPER + CTRL + K" (dsp ''hl.dsp.window.move({ direction = "up" })''))
        (bind "SUPER + L" (dsp ''hl.dsp.focus({ direction = "right" })''))
        (bind "SUPER + CTRL + L" (dsp ''hl.dsp.window.move({ direction = "right" })''))
        (bind "SUPER + 1" (dsp ''hl.dsp.focus({ workspace = 1 })''))
        (bind "SUPER + CTRL + 1" (dsp ''hl.dsp.window.move({ workspace = 1 })''))
        (bind "SUPER + 2" (dsp ''hl.dsp.focus({ workspace = 2 })''))
        (bind "SUPER + CTRL + 2" (dsp ''hl.dsp.window.move({ workspace = 2 })''))
        (bind "SUPER + 3" (dsp ''hl.dsp.focus({ workspace = 3 })''))
        (bind "SUPER + CTRL + 3" (dsp ''hl.dsp.window.move({ workspace = 3 })''))
        (bind "SUPER + 4" (dsp ''hl.dsp.focus({ workspace = 4 })''))
        (bind "SUPER + CTRL + 4" (dsp ''hl.dsp.window.move({ workspace = 4 })''))
        (bind "SUPER + 5" (dsp ''hl.dsp.focus({ workspace = 5 })''))
        (bind "SUPER + CTRL + 5" (dsp ''hl.dsp.window.move({ workspace = 5 })''))
        (bind "SUPER + 6" (dsp ''hl.dsp.focus({ workspace = 6 })''))
        (bind "SUPER + CTRL + 6" (dsp ''hl.dsp.window.move({ workspace = 6 })''))
        (bind "SUPER + 7" (dsp ''hl.dsp.focus({ workspace = 7 })''))
        (bind "SUPER + CTRL + 7" (dsp ''hl.dsp.window.move({ workspace = 7 })''))
        (bind "SUPER + 8" (dsp ''hl.dsp.focus({ workspace = 8 })''))
        (bind "SUPER + CTRL + 8" (dsp ''hl.dsp.window.move({ workspace = 8 })''))
        (bind "SUPER + 9" (dsp ''hl.dsp.focus({ workspace = 9 })''))
        (bind "SUPER + CTRL + 9" (dsp ''hl.dsp.window.move({ workspace = 9 })''))
      ];
    };
  };

  # Polkit agent, carried over from the retired niri module.
  systemd.user.services.hyprpolkitagent = {
    Unit = {
      Description = "Hyprland polkit authentication agent";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Install.WantedBy = [ "graphical-session.target" ];
    Service = {
      ExecStart = "${lib.getExe pkgs.hyprpolkitagent}";
      Restart = "on-failure";
    };
  };
}
