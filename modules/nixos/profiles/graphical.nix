{ config, pkgs, ... }:

let
  tailscale-serve-wait = pkgs.writeShellScript "tailscale-serve-wait" ''
    until ${pkgs.tailscale}/bin/tailscale status --json 2>/dev/null | grep -q '"BackendState": *"Running"'; do
      sleep 1
    done
  '';
in
{
  imports = [
    ./machine.nix
    ./workstation.nix
  ];

  boot = {
    consoleLogLevel = 3;
    kernelParams = [
      "quiet"
      "udev.log_level=3"
    ];
    plymouth.enable = true;
  };

  catppuccin = {
    accent = "red";
    autoEnable = true;
    enable = true;
    flavor = "latte";
  };

  environment = {
    # Host polkit policy for Bitwarden's "Unlock with system authentication".
    # Required so the in-session polkit agent can surface the
    # fingerprint/password gate for the native Bitwarden app.
    # No XML prolog: Nix indented strings keep the leading indent, and a
    # polkit/libxml2 declaration must sit at byte 0 or the policy is dropped.
    etc."polkit-1/actions/com.bitwarden.Bitwarden.policy".text = ''
      <policyconfig>
          <action id="com.bitwarden.Bitwarden.unlock">
              <description>Unlock Bitwarden</description>
              <message>Authenticate to unlock Bitwarden</message>
              <defaults>
                  <allow_any>no</allow_any>
                  <allow_inactive>no</allow_inactive>
                  <allow_active>auth_self</allow_active>
              </defaults>
          </action>
      </policyconfig>
    '';

    gnome.excludePackages = with pkgs; [
      decibels
      epiphany
      gnome-calculator
      gnome-calendar
      gnome-characters
      gnome-clocks
      gnome-connections
      gnome-contacts
      gnome-font-viewer
      gnome-logs
      gnome-maps
      gnome-music
      gnome-text-editor
      gnome-weather
      loupe
      papers
      showtime
      simple-scan
      snapshot
    ];

    sessionVariables.TERMINAL = "ghostty";

    # Gaming + laptop utilities the graphical session needs at the system level.
    systemPackages =
      with pkgs;
      let
        screenshot = [
          grim # capture
          slurp # region selection
          swappy # annotate/edit captures
        ];
        wayland = [
          xhost # lets gparted's root-launch wrapper grant root the Xwayland display
          xwayland-satellite # bridge x11 apps
        ];
      in
      [
        bitwarden-desktop # password manager
        brightnessctl # backlight/brightness keys under Niri
        ddcutil # DDC/CI external monitor brightness/control
        gparted-full # disk partition GUI (full FS tool set: resize/move any fs)
        nautilus # file manager GUI
        playerctl # media-key control for MPRIS players
      ]
      ++ screenshot
      ++ wayland;
  };

  hardware = {
    # WiFi / Bluetooth firmware for the laptop radios.
    bluetooth.enable = true;
    enableRedistributableFirmware = true;

    # Steam Input / Steam Controller udev rules (Valve's 60-steam-input.rules +
    # 60-steam-vr.rules) so gamepads grant the seated user uaccess without root.
    steam-hardware.enable = true;
  };

  programs = {
    dux-shell.enable = true;

    # GameMode: daemon that applies on-demand optimizations while a game holds
    # a request (CPU governor -> performance, process renice). Trigger per-game
    # with the `gamemoderun` wrapper in the launch options (e.g. `gamemoderun %command%`).
    # enableRenice defaults true, giving gamemoded CAP_SYS_NICE so it can renice.
    gamemode = {
      enable = true;
      settings = {
        # Optional NVIDIA side: pin the dGPU to fixed-performance so it doesn't
        # clock-drop under load (fps for heat). Best-effort under Wayland — the
        # NV-CONTROL write can no-op if there's no X display; harmless if so.
        # Drop this `custom` block to keep the adaptive PowerMizer default.
        custom = {
          # Resolves to the nvidia-settings store path (the nvidia package exposes
          # it as `config.hardware.nvidia.package.settings`). Pin the dGPU to
          # fixed-performance so it doesn't clock-drop under load (fps for heat).
          # Best-effort under Wayland — the NV-CONTROL write can no-op without an
          # X display; harmless. Drop this block to keep adaptive PowerMizer.
          end = "${config.hardware.nvidia.package.settings}/bin/nvidia-settings -a [gpu:0]/GPUPowerMizerMode=0";
          start = "${config.hardware.nvidia.package.settings}/bin/nvidia-settings -a [gpu:0]/GPUPowerMizerMode=1";
        };
        general.renice = 10; # nice the game process while GameMode is active
      };
    };

    # GameScope standalone binary with CAP_SYS_NICE so it can renice / go RT itself.
    # Your steam `gamescopeSession` already wraps Steam in gamescope; this makes the
    # bare `gamescope` command also cap_sys_nice-capable. Needs prime-offload (on).
    gamescope = {
      capSysNice = true;
      enable = true;
    };

    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
    };

    niri.enable = true;

    # OBS Studio — video recording and live streaming with recommended plugins
    # and virtual camera support (for Zoom/Teams). Hardware-accelerated on NVIDIA.
    obs-studio = {
      enable = true;
      enableVirtualCamera = true;
      plugins = with pkgs.obs-studio-plugins; [
        obs-vkcapture # Vulkan/OpenGL game capture
        advanced-scene-switcher # automated scene switching
        input-overlay # show keyboard/gamepad input on stream
        obs-composite-blur # blur filter with proper compositing
        obs-backgroundremoval # background removal filter
        obs-gstreamer # GStreamer source/encoder/filter
      ];
    };

    steam = {
      enable = true;
      # Make the Steam client itself enumerate the discrete NVIDIA GPU. On
      # prime-offload this laptop defaults Steam's client to the Intel iGPU (and
      # occasionally to the open-source NVK Mesa driver), so Steam's hardware
      # report shows "no NVIDIA card". The gamescope session wrapper below injects
      # the prime-offload env + NVIDIA-only Vulkan layer (the canonical set from
      # https://wiki.nixos.org/wiki/Nvidia: __NV_PRIME_RENDER_OFFLOAD=1,
      # __NV_PRIME_RENDER_OFFLOAD_PROVIDER=NVIDIA-G0, __VK_LAYER_NV_optimus=NVIDIA_only),
      # which makes the proprietary driver the one Steam enumerates.
      gamescopeSession = {
        enable = true;
        env = {
          __GLX_VENDOR_LIBRARY_NAME = "nvidia";
          __NV_PRIME_RENDER_OFFLOAD = "1";
          __NV_PRIME_RENDER_OFFLOAD_PROVIDER = "NVIDIA-G0";
          __VK_LAYER_NV_optimus = "NVIDIA_only";
        };
      };
      localNetworkGameTransfers.openFirewall = true;
      protontricks.enable = true;
      remotePlay.openFirewall = true;
    };
  };

  security = {
    pam.services.dankshell.fprintAuth = false;
    polkit.enable = true;
  };

  services = {
    # Comin declarative remote deployment — enables the systemd user service
    # that applies NixOS configurations from a remote builder.
    comin.desktop.enable = true;

    # GNOME desktop session — selectable at the greetd greeter
    # as an alternative to Niri. The .desktop file lands in
    # wayland-sessions and the greeter picks it up.
    desktopManager.gnome.enable = true;

    displayManager.dux-greeter = {
      compositor = {
        customConfig = ''
          hotkey-overlay {
              skip-at-startup
          }

          input {
              keyboard {
                  xkb {
                      layout "us"
                      variant "colemak"
                  }
              }
          }
        '';
        name = "niri";
      };
      enable = true;
      logs.save = true;
    };

    flatpak = {
      enable = true;
      overrides.settings.global.Context.filesystems = [
        "/nix/store:ro"
        "xdg-config/gtk-3.0:ro"
        "xdg-config/gtk-4.0:ro"
      ];
      packages = [
        "im.riot.Riot"
        "org.gnome.Calculator"
        "org.gnome.Calendar"
        "org.gnome.Characters"
        "org.gnome.Connections"
        "org.gnome.Contacts"
        "org.gnome.Decibels"
        "org.gnome.Epiphany"
        "org.gnome.Logs"
        "org.gnome.Loupe"
        "org.gnome.Maps"
        "org.gnome.Music"
        "org.gnome.Papers"
        "org.gnome.Showtime"
        "org.gnome.SimpleScan"
        "org.gnome.Snapshot"
        "org.gnome.TextEditor"
        "org.gnome.Weather"
        "org.gnome.clocks"
        "org.gnome.font-viewer"
        "org.pulseaudio.pavucontrol"
      ];
      update.auto.enable = true;
    };

    # Fingerprint reader stack. Wires pam_fprintd into the auth path so the
    # polkit agent can surface a fingerprint gate for Bitwarden's
    # "Unlock with system authentication". Enroll with `fprintd-enroll` as the user.
    fprintd.enable = true;

    # Secret Service daemon so Thunderbird's login manager stores credentials
    # encrypted (Niri ships no keyring today).
    gnome = {
      gnome-keyring.enable = true;
      gnome-online-accounts.enable = true;
      gnome-software.enable = true;
      sushi.enable = true;
    };

    # GVfs: trash, removable-media mount, and network shares for nautilus.
    gvfs.enable = true;

    # Let niri own the lid-close action (lock-and-suspend) instead of logind's
    # default suspend, which would race with niri's switch-events rule.
    logind.settings.Login = {
      HandleLidSwitch = "ignore";
      HandleLidSwitchDocked = "ignore";
    };

    pcscd.enable = true;

    # XWayland for the rare X11 app under Niri. Keep xserver on for the XWayland socket.
    # videoDrivers = [ "nvidia" ] is supplied by nixos-hardware's common-gpu-nvidia.
    xserver.enable = true;
  };

  # Expose LM Studio over Tailscale HTTPS (ts.net endpoint on :1234). Runs after
  # tailscaled is up; `serve` persists in tailscaled state after first apply.
  systemd.services.tailscale-serve-lmstudio = {
    after = [ "tailscaled.service" ];
    description = "Expose LM Studio over Tailscale serve";
    script = ''
      ${pkgs.tailscale}/bin/tailscale serve --yes --bg --https=1234 http://127.0.0.1:1234
    '';
    serviceConfig = {
      ExecStartPre = "+${tailscale-serve-wait}";
      RemainAfterExit = true;
      Restart = "on-failure";
      RestartSec = "5s";
      Type = "oneshot";
    };
    wantedBy = [ "multi-user.target" ];
    wants = [ "tailscaled.service" ];
  };

  systemd.user.services.dms.unitConfig.ConditionEnvironment = "XDG_CURRENT_DESKTOP=niri";

  xdg.portal.enable = true;
}
