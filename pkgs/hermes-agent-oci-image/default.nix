{
  pkgs,
  lib,
  package,
  plugins,
  ...
}:

let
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
      substituteInPlace $out/share/hermes-agent/plugins/platforms/discord/adapter_opus.py \
        --replace-fail 'ctypes.util.find_library("opus")' '"${lib.getLib pkgs.libopus}/lib/libopus.so.0"'
    '';
  });
  graphicsDriver = pkgs.linkFarm "hermes-agent-graphics-driver" { "run/opengl-driver" = pkgs.mesa; };
  honchoAi = package.python.pkgs.callPackage ../honcho-ai { };
  share = pkgs.linkFarm "hermes-agent-share" (
    lib.mapAttrs' (name: lib.nameValuePair "usr/share/hermes/plugins/${name}") plugins
  );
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
      "FONTCONFIG_FILE=${pkgs.makeFontsConf { fontDirectories = [ pkgs.dejavu_fonts ]; }}"
      "HOME=/var/hermes"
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
    pkgs.gh
    pkgs.gh-stack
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
    pkgs.whisper-cpp-vulkan
    pkgs.yarn
    pkgs.busybox
    graphicsDriver
    hermesAgentWithPlugins
    share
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
