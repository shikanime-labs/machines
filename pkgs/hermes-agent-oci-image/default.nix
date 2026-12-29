{
  pkgs,
  lib,
  cuaDriver,
  package,
  ...
}:

let
  bravePolicies = pkgs.linkFarm "brave-policies" {
    "etc/brave/policies/managed/telemetry.json" = json.generate "brave-telemetry.json" {
      BraveP3AEnabled = false;
      BraveStatsPingEnabled = false;
      MetricsReportingEnabled = false;
    };
  };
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
  hermesAgent = pkgs.callPackage ../hermes-agent {
    package = package.override {
      extraDependencyGroups = [
        "computer-use"
        "piper"
      ];
      extraPythonPackages = plugins;
    };
  };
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
  plugins =
    let
      advancedDelegation = pkgs.callPackage ../hermes-agent-plugins-advanced-delegation {
        inherit (package) python;
      };
      google = pkgs.callPackage ../hermes-agent-plugins-google { inherit (package) python; };
      googleMeet = pkgs.callPackage ../hermes-agent-plugins-google-meet { inherit (package) python; };
      hermesMobileAppConnector = pkgs.callPackage ../hermes-agent-plugins-hermes-mobile-app-connector {
        inherit (package) python;
      };
      hermesSecurity = pkgs.callPackage ../hermes-agent-plugins-hermes-security {
        inherit (package) python;
      };
      honchoAi = package.python.pkgs.callPackage ../honcho-ai { };
      mcpServe = pkgs.callPackage ../hermes-agent-plugins-mcp-serve { inherit (package) python; };
      memoryWiki = pkgs.callPackage ../hermes-agent-plugins-memory-wiki { inherit (package) python; };
      obsidian = pkgs.callPackage ../hermes-agent-plugins-obsidian { inherit (package) python; };
      proofFinder = pkgs.callPackage ../hermes-agent-plugins-proof-finder { inherit (package) python; };
      rea = pkgs.callPackage ../hermes-agent-plugins-rea { inherit (package) python; };
    in
    [
      honchoAi
      advancedDelegation
      google
      googleMeet
      hermesMobileAppConnector
      hermesSecurity
      mcpServe
      memoryWiki
      obsidian
      proofFinder
      rea
    ];
  json = pkgs.formats.json { };
  python = pkgs.python3.withPackages (ps: [
    ps.mpmath
    ps.numpy
    ps.scipy
    ps.sympy
    ps.z3-solver
  ]);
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
      "DO_NOT_TRACK=1"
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
    pkgs.bubblewrap
    pkgs.coreutils
    pkgs.curl
    pkgs.defuddle
    pkgs.diffutils
    pkgs.elan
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
    pkgs.poppler-utils
    python
    pkgs.ripgrep
    pkgs.tectonic
    pkgs.yarn
    pkgs.busybox
    bravePolicies
    dbusConf
    desktop
    fontsConf
    gh
    gitConfig
    graphicsDrivers
    hermesAgent
    etcPasswd
    etcGroup
    etcShadow
    etcGshadow
  ];
  fakeRootCommands = ''
    mkdir -p ./tmp ./var/hermes
    chmod 1777 ./tmp
    chown 65532:65532 ./var/hermes

    # Hermes reads the dashboard pages of plugins only from its plugins folder.
    pluginsDir=.$(readlink -f ${hermesAgent}/share/hermes-agent/plugins)
    mkdir -p $pluginsDir
    for plugin in ${toString plugins}; do
      if [ -d $plugin/share/hermes-agent/plugins ]; then
        ln -s $plugin/share/hermes-agent/plugins/* $pluginsDir
      fi
    done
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
