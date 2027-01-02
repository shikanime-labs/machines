{
  cuaDriver,
  lib,
  package,
  pkgs,
  ...
}:

let
  agentBrowser = pkgs.callPackage ../agent-browser { };
  builders = pkgs.callPackage ../../modules/lib/builders.nix { };
  fleet = pkgs.callPackage ../../modules/lib/fleet.nix { };
  bravePolicies = pkgs.linkFarm "brave-policies" {
    "etc/brave/policies/managed/telemetry.json" = json.generate "brave-telemetry.json" {
      BraveP3AEnabled = false;
      BraveStatsPingEnabled = false;
      MetricsReportingEnabled = false;
    };
  };
  desktop = pkgs.buildEnv {
    extraPrefix = "/usr";
    name = "hermes-agent-desktop";
    paths = [
      pkgs.adwaita-icon-theme
      pkgs.dbus
      pkgs.gimp
      pkgs.gnome-themes-extra
      pkgs.hicolor-icon-theme
      pkgs.inkscape
      pkgs.libreoffice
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
    package = package.override (previous: {
      extraDependencyGroups = [
        "computer-use"
        "piper"
      ];
      extraPythonPackages = plugins;
      # Hermes reads the dashboard folders of plugins only from its plugins folder.
      lib = previous.lib // {
        cleanSourceWith =
          args:
          if baseNameOf args.src == "plugins" then
            pkgs.applyPatches {
              name = "hermes-agent-plugins";
              postPatch = ''
                for plugin in ${toString plugins}; do
                  if [ -d $plugin/share/hermes-agent/plugins ]; then
                    ln -s $plugin/share/hermes-agent/plugins/* .
                  fi
                done
              '';
              src = previous.lib.cleanSourceWith args;
            }
          else
            previous.lib.cleanSourceWith args;
      };
    });
  };
  fontsConf = pkgs.linkFarm "hermes-agent-fonts-conf" {
    "etc/fonts/fonts.conf" = pkgs.makeFontsConf {
      fontDirectories = [
        pkgs.caladea
        pkgs.carlito
        pkgs.dejavu_fonts
        pkgs.liberation_ttf
      ];
    };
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
    "gh/extensions/gh-pr-artifact/gh-pr-artifact" = lib.getExe ghPrArtifact;
    "gh/extensions/gh-stack/gh-stack" = lib.getExe pkgs.gh-stack;
  };
  ghPrArtifact = pkgs.callPackage ../gh-pr-artifact { };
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
      advancedDelegation = package.python.pkgs.callPackage ../hermes-agent-plugin-advanced-delegation { };
      claudeSubscription = package.python.pkgs.callPackage ../hermes-agent-plugin-claude-subscription { };
      google = package.python.pkgs.callPackage ../hermes-agent-plugin-google { };
      googleMeet = package.python.pkgs.callPackage ../hermes-agent-plugin-google-meet { };
      honchoAi = package.python.pkgs.callPackage ../honcho-ai { };
      mcpServe = package.python.pkgs.callPackage ../hermes-agent-plugin-mcp-serve { };
      mobileAppConnector =
        package.python.pkgs.callPackage ../hermes-agent-plugin-mobile-app-connector
          { };
      obsidian = package.python.pkgs.callPackage ../hermes-agent-plugin-obsidian { };
      proofFinder = package.python.pkgs.callPackage ../hermes-agent-plugin-proof-finder { };
      rea = package.python.pkgs.callPackage ../hermes-agent-plugin-rea { inherit (pkgs) nodejs; };
      security = package.python.pkgs.callPackage ../hermes-agent-plugin-security { };
    in
    [
      honchoAi
      advancedDelegation
      claudeSubscription
      google
      googleMeet
      mcpServe
      mobileAppConnector
      obsidian
      proofFinder
      rea
      security
    ];
  json = pkgs.formats.json { };
  sshConf = pkgs.linkFarm "hermes-agent-ssh-conf" {
    "etc/ssh/ssh_config" = pkgs.writeText "ssh_config" ''
      Host *
        StrictHostKeyChecking yes
    '';
    "etc/ssh/ssh_known_hosts" = pkgs.writeText "ssh_known_hosts" (
      lib.concatLines (
        lib.mapAttrsToList (
          name:
          {
            extraHostNames ? [ ],
            publicKey,
          }:
          "${lib.concatStringsSep "," ([ name ] ++ extraHostNames)} ${publicKey}"
        ) (builders.mkSshKnownHosts { inherit (fleet) hosts services; })
      )
    );
  };
  python = package.python.withPackages (ps: [
    ps.mpmath
    ps.numpy
    ps.openpyxl
    ps.pdfplumber
    ps.pypdf
    ps.python-docx
    ps.python-pptx
    ps.reportlab
    ps.scipy
    ps.sympy
    ps.z3-solver
  ]);
  tesseract = pkgs.tesseract.override {
    enableLanguages = [
      "eng"
      "fra"
    ];
  };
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
    ExposedPorts."8644/tcp" = { };
    User = "65532:65532";
  };
  contents = [
    pkgs.dockerTools.caCertificates
    pkgs.dockerTools.usrBinEnv
    agentBrowser
    pkgs.bash
    pkgs.bitwarden-cli
    pkgs.brave
    pkgs.brave-origin
    pkgs.bubblewrap
    pkgs.chromium
    pkgs.claude-code
    pkgs.codex
    pkgs.coreutils
    pkgs.curl
    pkgs.defuddle
    pkgs.diffutils
    pkgs.duckdb
    pkgs.elan
    pkgs.exiftool
    pkgs.ffmpeg-headless
    pkgs.findutils
    pkgs.gawk
    pkgs.git
    pkgs.git-lfs
    pkgs.gnugrep
    pkgs.gnupg
    pkgs.gnused
    pkgs.gnutar
    pkgs.google-chrome
    pkgs.gzip
    pkgs.himalaya
    pkgs.imagemagick
    pkgs.jq
    pkgs.kubectl
    pkgs.mediainfo
    pkgs.microsoft-edge
    pkgs.nodejs
    sshConf
    pkgs.openssh
    pkgs.pandoc
    pkgs.poppler-utils
    python
    pkgs.qpdf
    pkgs.ripgrep
    pkgs.sqlite
    pkgs.tectonic
    tesseract
    pkgs.yarn
    pkgs.yq-go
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
