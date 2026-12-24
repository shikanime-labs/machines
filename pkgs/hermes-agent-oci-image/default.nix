{
  pkgs,
  lib,
  hermes-agent,
  plugins,
  skills,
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
  share = pkgs.linkFarm "hermes-agent-share" (
    [
      {
        name = "share/hermes/skills";
        path = skills;
      }
    ]
    ++ map (plugin: {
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
    hermes-agent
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
