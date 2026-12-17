{ config, lib, ... }:

let
  cfg = config.nix.gc;
  enableCheck = cfg.automatic && cfg.minFreeInodePercent > 0;
in
{
  options.nix.gc = {
    checkInterval = lib.mkOption {
      type = lib.types.singleLineStr;
      default = "15min";
      description = ''
        How often free inodes are checked against
        {option}`nix.gc.minFreeInodePercent`, as a time span in the format
        specified by {manpage}`systemd.time(7)`.
      '';
    };

    minFreeInodePercent = lib.mkOption {
      type = lib.types.ints.between 0 100;
      default = 30;
      description = ''
        Free inodes on the filesystem holding the nix store, as a percentage of
        its total, below which the garbage collector runs regardless of its
        schedule. Zero disables the check.
      '';
    };
  };

  config = {
    # Make home-manager use packages from system
    home-manager = {
      backupFileExtension = "backup-before-nix";
      useGlobalPkgs = true;
      useUserPackages = true;
    };

    nix = {
      # Cleanup disk weekly
      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 30d";
      };

      # Optimize nix store weekly
      optimise = {
        automatic = true;
        dates = [ "weekly" ];
      };

      # Allow wheel users to interact with the daemon
      settings = {
        download-buffer-size = 524288000;
        trusted-users = [ "@wheel" ];
      };

    };

    # This value determines the NixOS release from which the default
    # settings for stateful data, like file locations and database versions
    # on your system were taken It‘s perfectly fine and recommended to leave
    # this value at the release version of the first install of this system
    # Before changing this value read the documentation for this option
    # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html)
    system.stateVersion = "26.05";

    systemd.services.nix-gc-pressure = lib.mkIf enableCheck {
      description = "Nix store garbage collection on inode pressure";
      restartIfChanged = false;
      script = ''
        read -r free total < <(stat -f -c '%d %c' /nix/store)
        if (( free * 100 < total * ${toString cfg.minFreeInodePercent} )); then
          systemctl start nix-gc.service
        fi
      '';
      serviceConfig.Type = "oneshot";
    };

    systemd.timers.nix-gc-pressure = lib.mkIf enableCheck {
      timerConfig = {
        OnBootSec = cfg.checkInterval;
        OnUnitActiveSec = cfg.checkInterval;
      };
      wantedBy = [ "timers.target" ];
    };
  };
}
