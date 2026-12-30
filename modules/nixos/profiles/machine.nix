{ pkgs, ... }:

let
  builders = pkgs.callPackage ../../lib/builders.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
in
{
  imports = [ ./base.nix ];
  environment.variables.CUA_DRIVER_RS_TELEMETRY_ENABLED = "0";
  # Force glibc to prefer IPv4 over IPv6 for dual-stack destinations.
  networking.getaddrinfo.precedence = {
    "2002::/16" = 30;
    "::/0" = 40;
    "::/96" = 20;
    "::1/128" = 50;
    "::ffff:0:0/96" = 100;
  };
  programs = {
    chromium = {
      enable = true;
      extraOpts = {
        BraveP3AEnabled = false;
        BraveStatsPingEnabled = false;
        MetricsReportingEnabled = false;
      };
    };
    nix-ld = {
      enable = true;
      libraries = [
        pkgs.stdenv.cc.cc.lib
        pkgs.zlib
      ];
    };
    ssh = {
      extraConfig = ''
        Host *
          StrictHostKeyChecking yes
      '';
      knownHosts = builders.mkSshKnownHosts { inherit (fleet) hosts services; };
    };
  };
  services = {
    avahi = {
      enable = true;
      nssmdns4 = true;
      nssmdns6 = true;
      settings.publish = {
        disable-publishing = false;
        publish-addresses = true;
        publish-workstation = true;
      };
    };
    cua-driver.enable = true;
    fail2ban.enable = true;
    openssh = {
      enable = true;
      openFirewall = true;
      settings = {
        KbdInteractiveAuthentication = false;
        PasswordAuthentication = false;
      };
    };
    tailscale = {
      enable = true;
      extraUpFlags = [
        "--accept-routes"
        "--ssh"
      ];
      openFirewall = true;
      useRoutingFeatures = "both";
    };
    # Userspace hardware watchdog + system resource monitor
    watchdogd = {
      enable = true;
      settings = {
        meminfo.enabled = true;
        timeout = 120; # Increased from 15s to prevent premature reboots
      };
    };
  };
  systemd = {
    # XFS no longer panics on I/O errors: on USB-backed nodes a transient
    # enclosure I/O error was panicking the kernel and reboot-looping. Let XFS
    # remount read-only and ride out the hiccup instead.
    oomd.enable = true;
  };
  # zram swap so the kernel OOM-killer isn't the first responder on small nodes.
  # PSI is enabled by default on NixOS std kernel; that also lets systemd-oomd run.
  zramSwap.enable = true;
}
