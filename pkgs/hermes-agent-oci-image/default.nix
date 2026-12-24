{
  pkgs,
  lib,
  hermesAgent,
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
  hermesAgentWithPlugins =
    (hermesAgent.override {
      extraDependencyGroups = [
        "computer-use"
        "piper"
      ];
      extraPythonPackages = [ (hermesAgent.python.pkgs.callPackage ../honcho-ai { }) ];
    }).overrideAttrs
      (previousAttrs: {
        postInstall = (previousAttrs.postInstall or "") + ''
          rm $out/share/hermes-agent/plugins
          cp --no-preserve=mode -rL ${hermesAgent}/share/hermes-agent/plugins $out/share/hermes-agent/plugins
          substituteInPlace $out/share/hermes-agent/plugins/platforms/discord/adapter_opus.py \
            --replace-fail 'ctypes.util.find_library("opus")' '"${lib.getLib pkgs.libopus}/lib/libopus.so.0"'
        '';
      });
  share = pkgs.linkFarm "hermes-agent-share" (
    map (plugin: {
      name = "share/hermes/plugins/${lib.getName plugin}";
      path = plugin;
    }) plugins
  );
in

pkgs.dockerTools.buildLayeredImage {
  config = {
    Entrypoint = [
      "hermes"
      "gateway"
    ];
    Env = [ "HOME=/var/hermes" ];
    ExposedPorts = {
      "8644/tcp" = { };
    };
    User = "65532:65532";
  };

  contents = [
    pkgs.dockerTools.caCertificates
    pkgs.dockerTools.usrBinEnv
    pkgs.bash
    pkgs.busybox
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
