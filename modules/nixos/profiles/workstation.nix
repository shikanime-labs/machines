{ pkgs, ... }:

{
  imports = [
    ./machine.nix
    ./monitoring.nix
  ];
  programs = {
    gnupg.agent = {
      enable = true;
      enableExtraSocket = true;
      pinentryPackage = pkgs.pinentry-all;
      settings.default-cache-ttl = 60 * 60;
    };
    nix-ld = {
      enable = true;
      libraries = with pkgs; [
        stdenv.cc.cc.lib
        zlib
      ];
    };
  };
  # comin intentionally absent — workstations deploy outside the cluster
  # channel.
  services.vlagent = {
    enable = true;
    extraArgs = [
      "-fileCollector.glob=/var/log/*.log"
      "-tmpDataPath=/var/cache/vlagent"
    ];
    remoteWrite.url = "https://logs.i.shikanime.studio/insert/native";
  };
  virtualisation.docker = {
    autoPrune.enable = true;
    enable = true;
    rootless = {
      enable = true;
      setSocketVariable = true;
    };
  };
}
