{ lib, pkgs, ... }:

{
  # Vicinae replaces the Noctalia launcher, panels, clipboard history,
  # emoji picker, and calculator.
  catppuccin = {
    hyprlock.enable = true;
    mako.enable = true;
    vicinae.enable = true;
    waybar.enable = true;
  };

  # Scratchpad terminal bound to Super+grave.
  home.packages = [ pkgs.nirius ];

  # Hyprlock + hypridle replace the Noctalia session bits.
  programs.hyprlock = {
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

  programs.vicinae = {
    enable = true;
    settings = {
      launcher_window.blur = true;
      telemetry.system_info = false;
    };
    systemd.enable = true;
  };

  # Waybar replaces the Noctalia bar.
  programs.waybar = {
    enable = true;
    settings.mainBar = {
      backlight = {
        device = "intel_backlight";
        format = "{percent}% sun";
      };
      battery = {
        format = "{capacity}% bat";
        format-charging = "{capacity}%chg";
        states = {
          critical = 15;
          warning = 30;
        };
      };
      clock = {
        format = "{:%H:%M}";
        format-alt = "{:%a %d %b %H:%M}";
      };
      height = 34;
      layer = "top";
      margin = "8 12 0 12";
      modules-left = [
        "niri/workspaces"
        "niri/window"
      ];
      modules-right = [
        "tray"
        "pulseaudio"
        "backlight"
        "battery"
        "clock"
      ];
      "niri/window" = {
        format = "{}";
        max-length = 60;
      };
      "niri/workspaces" = {
        format = "{index}";
      };
      position = "top";
      pulseaudio = {
        format = "{volume}% {icon}";
        format-icons.default = [
          "low"
          "mid"
          "high"
        ];
        format-muted = "muted";
      };
      tray = {
        icon-size = 18;
        spacing = 4;
      };
    };
    systemd = {
      enable = true;
      targets = [ "graphical-session.target" ];
    };
  };

  services.hypridle = {
    enable = true;
    settings = {
      general = {
        before_sleep_cmd = "hyprlock";
        lock_cmd = "hyprlock";
      };
      listener = [
        {
          on-timeout = "hyprlock";
          timeout = 300;
        }
        {
          on-resume = "niri msg action power-on-monitors";
          on-timeout = "niri msg action power-off-monitors";
          timeout = 600;
        }
      ];
    };
  };

  # Mako replaces Noctalia notifications.
  services.mako = {
    enable = true;
    settings = {
      border-radius = 12;
      border-size = 2;
      default-timeout = 5000;
      height = 200;
      layer = "top";
      width = 400;
    };
  };

  # Mako's HM module ships no systemd integration; run it as a session service.
  systemd.user.services.mako = {
    Install.WantedBy = [ "graphical-session.target" ];
    Service = {
      ExecStart = "${lib.getExe pkgs.mako}";
      Restart = "on-failure";
    };
    Unit = {
      After = [ "graphical-session.target" ];
      Description = "mako notification daemon";
      PartOf = [ "graphical-session.target" ];
    };
  };
}
