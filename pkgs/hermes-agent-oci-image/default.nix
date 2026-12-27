{
  pkgs,
  lib,
  cuaDriver,
  package,
  ...
}:

let
  desktop = pkgs.buildEnv {
    name = "hermes-agent-desktop";
    extraPrefix = "/usr";
    paths = [
      pkgs.adwaita-icon-theme
      pkgs.dbus
      pkgs.gnome-themes-extra
      pkgs.hicolor-icon-theme
      pkgs.setxkbmap
      pkgs.tigervnc
      pkgs.xauth
      pkgs.xdpyinfo
      pkgs.xfce4-panel
      pkgs.xfce4-settings
      pkgs.xfce4-terminal
      pkgs.xfconf
      pkgs.xfdesktop
      pkgs.xfwm4
      pkgs.xprop
      pkgs.xset
      pkgs.xsetroot
    ];
    pathsToLink = [
      "/bin"
      "/share"
    ];
  };
  dbusConf = pkgs.linkFarm "hermes-agent-dbus-conf" {
    "etc/dbus-1" = pkgs.makeDBusConf.override { serviceDirectories = [ pkgs.xfconf ]; };
  };
  etcPasswd = pkgs.writeTextDir "etc/passwd" ''
    root:x:0:0::/root:${pkgs.runtimeShell}
    hermes:x:65532:65532::/var/hermes:${pkgs.runtimeShell}
  '';
  etcGroup = pkgs.writeTextDir "etc/group" ''
    root:x:0:
    hermes:x:65532:
  '';
  etcShadow = pkgs.writeTextDir "etc/shadow" ''
    root:!x:::::::
    hermes:!:::::::
  '';
  etcGshadow = pkgs.writeTextDir "etc/gshadow" ''
    root:x::
    hermes:x::
  '';
  hermesAgent = package.override {
    extraDependencyGroups = [
      "computer-use"
      "piper"
    ];
    extraPythonPackages = [ honchoAi ];
  };
  hermesAgentWithPlugins = hermesAgent.overrideAttrs (previousAttrs: {
    postInstall = (previousAttrs.postInstall or "") + ''
      rm $out/share/hermes-agent/plugins
      cp --no-preserve=mode -rL ${package}/share/hermes-agent/plugins $out/share/hermes-agent/plugins
      substituteInPlace $out/share/hermes-agent/plugins/platforms/discord/adapter.py \
        --replace-fail 'from plugins.platforms.discord.adapter_opus import' 'from .adapter_opus import'
      substituteInPlace $out/share/hermes-agent/plugins/platforms/discord/adapter_opus.py \
        --replace-fail 'ctypes.util.find_library("opus")' '"${lib.getLib pkgs.libopus}/lib/libopus.so.0"'
    '';
  });
  fontsConf = pkgs.linkFarm "hermes-agent-fonts-conf" {
    "etc/fonts/fonts.conf" = pkgs.makeFontsConf { fontDirectories = [ pkgs.dejavu_fonts ]; };
  };
  gh = pkgs.symlinkJoin {
    name = "hermes-agent-gh";
    nativeBuildInputs = [ pkgs.makeWrapper ];
    paths = [ pkgs.gh ];
    postBuild = ''
      wrapProgram $out/bin/gh --set XDG_DATA_HOME ${ghData}
    '';
  };
  ghData = pkgs.linkFarm "hermes-agent-gh-data" {
    "gh/extensions/gh-stack/gh-stack" = lib.getExe pkgs.gh-stack;
  };
  gitConfig = pkgs.writeTextDir "etc/gitconfig" (
    lib.generators.toGitINI {
      credential = lib.genAttrs [ "https://gist.github.com" "https://github.com" ] (_: {
        helper = "!gh auth git-credential";
      });
    }
  );
  graphicsDrivers = pkgs.linkFarm "hermes-agent-graphics-drivers" {
    "run/opengl-driver" = pkgs.mesa;
  };
  honchoAi = package.python.pkgs.callPackage ../honcho-ai { };
in
pkgs.dockerTools.buildLayeredImage {
  config = {
    Entrypoint = [
      "hermes"
      "gateway"
    ];
    Env = [
      "AGENT_BROWSER_ARGS=--no-sandbox"
      "AGENT_BROWSER_EXECUTABLE_PATH=${lib.getExe pkgs.brave}"
      "HERMES_CUA_DRIVER_CMD=${lib.getExe' cuaDriver "cua-driver"}"
      "HERMES_HOME=/var/hermes"
    ];
    ExposedPorts = {
      "8644/tcp" = { };
    };
    User = "65532:65532";
  };
  contents = [
    pkgs.dockerTools.caCertificates
    pkgs.dockerTools.usrBinEnv
    pkgs.agent-browser
    pkgs.bash
    pkgs.bitwarden-cli
    pkgs.brave
    pkgs.coreutils
    pkgs.curl
    pkgs.diffutils
    pkgs.ffmpeg-headless
    pkgs.findutils
    pkgs.gawk
    pkgs.git
    pkgs.git-lfs
    pkgs.gnugrep
    pkgs.gnupg
    pkgs.gnused
    pkgs.gnutar
    pkgs.gzip
    pkgs.himalaya
    pkgs.jq
    pkgs.kubectl
    pkgs.nodejs
    pkgs.openssh
    pkgs.python3
    pkgs.ripgrep
    pkgs.yarn
    pkgs.busybox
    dbusConf
    desktop
    fontsConf
    gh
    gitConfig
    graphicsDrivers
    hermesAgentWithPlugins
    etcPasswd
    etcGroup
    etcShadow
    etcGshadow
  ];
  fakeRootCommands = ''
    mkdir -p ./tmp ./var/hermes
    chmod 1777 ./tmp
    chown 65532:65532 ./var/hermes
  '';
  meta = with lib; {
    description = "Hermes agent gateway (brain) container";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
  name = "hermes-agent";
  tag = "latest";
}
