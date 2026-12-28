require("hyprland.lib")
require("hyprland.general")
require("hyprland.rules")
require("hyprland.keybinds")

for _, name in ipairs({ "hyprland/colors", "hyprland/shellOverrides/main", "monitors", "workspaces" }) do
    if is_file_exists(HOME .. "/.config/hypr/" .. name .. ".lua") then
        require((name:gsub("/", ".")))
    end
end

hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

hl.config({
    input = {
        kb_layout = "us,us,fr",
        kb_variant = "colemak,,",
        kb_options = "grp:rwin_toggle,grp_led:scroll",
    },
})

hl.on("hyprland.start", function()
    hl.exec_cmd("bash $HOME/.config/hypr/custom/scripts/__restore_video_wallpaper.sh")
end)

hl.bind("SUPER + Space", hl.dsp.exec_cmd("qs -c $qsConfig ipc call search toggle || fuzzel"))
hl.bind("SUPER + SHIFT + Slash", hl.dsp.global("quickshell:cheatsheetToggle"))
hl.bind("SUPER + SHIFT + E", hl.dsp.global("quickshell:sessionToggle"))
hl.bind("SUPER + ALT + L", hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind("SUPER + Grave", hl.dsp.workspace.toggle_special("special"))
hl.bind("ALT + Tab", hl.dsp.window.cycle_next(), { description = "Window: Focus next" })
hl.bind("ALT + Print", hl.dsp.exec_cmd("hyprshot --mode window --mode active --raw | swappy -f -"),
    { description = "Utilities: Screenshot window >> editor" })
for i = 1, 9 do
    hl.bind("CTRL + SUPER + " .. i, hl.dsp.window.move({ workspace = i, follow = true }),
        { description = "Window: Move to workspace " .. i })
end
