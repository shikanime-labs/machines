-- Hyprland keybinds. Loaded by the home-manager module through extraLuaFiles.
-- Without a config file Hyprland generates its own example, which targets a KDE desktop
-- and binds SUPER+Q to a terminal, so the minimum is spelled out here.
local bind = hl.bind
local exec = hl.dsp.exec_cmd

bind("SUPER + T", exec("ghostty"))
bind("SUPER + SPACE", exec("vicinae toggle"))
bind("SUPER + ALT + L", exec("hyprlock"))
bind("SUPER + Q", hl.dsp.window.close())
