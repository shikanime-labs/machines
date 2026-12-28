{ pkgs, ... }:

let
  dots-hyprland = pkgs.callPackage ../../pkgs/dots-hyprland { };
in
{
  catppuccin.hyprland.enable = false;
  home = {
    packages = with pkgs; [
      adw-gtk3
      bc
      cava
      curl
      ffmpeg
      file
      hanken-grotesk
      hyprpicker
      hyprshot
      hyprsunset
      imagemagick
      jq
      kde-material-you-colors
      kdePackages.kdialog
      libnotify
      libqalculate
      libsecret
      material-symbols
      matugen
      mpvpaper
      nerd-fonts.jetbrains-mono
      nwg-displays
      procps
      psmisc
      pulseaudio
      readexpro
      rubik
      songrec
      tesseract
      translate-shell
      twemoji-color-font
      wf-recorder
      wl-clipboard
      wtype
      xdg-user-dirs
    ];
    pointerCursor = {
      enable = true;
      name = "Bibata-Modern-Classic";
      package = pkgs.bibata-cursors;
      size = 24;
    };
  };
  programs = {
    hyprlock = {
      enable = true;
      settings = {
        background = [
          {
            blur_passes = 2;
            blur_size = 8;
            path = "screenshot";
          }
        ];
        general = {
          grace = 5;
          hide_cursor = true;
        };
        input-field = [
          {
            dots_center = true;
            monitor = "";
            outline_size = 2;
            size = "300, 50";
          }
        ];
      };
    };
    quickshell = {
      activeConfig = "ii";
      configs.ii = "${dots-hyprland}/share/dots-hyprland/quickshell";
      enable = true;
      package = dots-hyprland;
      systemd.enable = true;
    };
  };
  services = {
    cliphist.enable = true;
    hypridle = {
      enable = true;
      settings = {
        general = {
          after_sleep_cmd = "qs -c ii ipc call lock focus";
          before_sleep_cmd = "loginctl lock-session";
          inhibit_sleep = 3;
          lock_cmd = "qs -c ii ipc call lock activate || pidof hyprlock || hyprlock";
        };
        listener = [
          {
            on-timeout = "loginctl lock-session";
            timeout = 300;
          }
          {
            on-resume = "hyprctl dispatch 'hl.dsp.dpms({ action = \"enable\" })'";
            on-timeout = "hyprctl dispatch 'hl.dsp.dpms({ action = \"disable\" })'";
            timeout = 600;
          }
          {
            on-timeout = "systemctl suspend";
            timeout = 900;
          }
        ];
      };
    };
  };
  wayland = {
    systemd.target = "hyprland-session.target";
    windowManager.hyprland = {
      configType = "lua";
      enable = true;
      extraLuaFiles = {
        "custom/variables" = {
          autoLoad = false;
          content = ./hyprland/variables.lua;
        };
        desktop = ./hyprland/desktop.lua;
      };
      systemd.variables = [ "--all" ];
    };
  };
  xdg.configFile = {
    "hypr/hyprland" = {
      recursive = true;
      source = "${dots-hyprland}/share/dots-hyprland/hypr";
    };
    matugen.source = "${dots-hyprland}/share/dots-hyprland/matugen";
  };
}
