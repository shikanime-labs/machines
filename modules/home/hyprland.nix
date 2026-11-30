{ ... }:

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
    };

    # Keybinds live in a plain Lua file; the module writes it under hypr/ and requires it.
    extraLuaFiles.bindings = ./hyprland-binds.lua;
  };

  services.hyprpolkitagent.enable = true;
}
