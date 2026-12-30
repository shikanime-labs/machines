{ pkgs, ... }:

let
  builders = pkgs.callPackage ../../lib/builders.nix { };
  fleet = pkgs.callPackage ../../lib/fleet.nix { };
in
{
  imports = [ ./base.nix ];
  environment.variables.HOMEBREW_NO_ANALYTICS = "1";
  homebrew = {
    brews = [
      "mas"
      "mpv"
      "ollama"
      "openssl"
      "pinentry-mac"
      "pinentry"
      "pkg-config"
    ];
    casks = [
      "appcleaner"
      "dbeaver-community"
      "deepseek-harness"
      "discord"
      "element"
      "firefox"
      "google-chrome"
      "google-drive"
      "ibkr"
      "jellyfin-media-player"
      "macfuse"
      "mattermost"
      "microsoft-edge"
      "obs"
      "rancher"
      "spotify"
      "syncthing-app"
      "tailscale-app"
      "transmission"
      "windows-app"
      "wireshark-app"
      "xquartz"
      "zen"
      "zoom"
    ];
    enable = true;
    enableZshIntegration = true;
    masApps = {
      Amphetamine = 937984704;
      Bitwarden = 1352778147;
      Velja = 1607635845;
      Xcode = 497799835;
    };
  };
  launchd.daemons.tailscale-serve-a2a = {
    command = pkgs.writeShellScript "tailscale-serve-a2a" ''
      until /Applications/Tailscale.app/Contents/MacOS/Tailscale status --json 2>/dev/null | grep -q '"BackendState": *"Running"'; do
        sleep 1
      done
      /Applications/Tailscale.app/Contents/MacOS/Tailscale serve --yes --bg --https=9900 http://127.0.0.1:9900
    '';
    serviceConfig = {
      KeepAlive.SuccessfulExit = false;
      Label = "org.nixos.tailscale-serve-a2a";
      RunAtLoad = true;
      StandardErrorPath = "/var/log/tailscale-serve-a2a.log";
      StandardOutPath = "/var/log/tailscale-serve-a2a.log";
    };
  };
  networking.applicationFirewall = {
    enable = true;
    enableStealthMode = true;
  };
  programs = {
    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
    };
    ssh = {
      extraConfig = ''
        Host *
          StrictHostKeyChecking yes
      '';
      knownHosts = builders.mkSshKnownHosts { inherit (fleet) hosts services; };
    };
    zsh.enable = true;
  };
}
