{
  pkgs,
  lib,
  hermes-agent,
  ...
}:

let
  etcPasswd = pkgs.writeTextDir "etc/passwd" ''
    root:x:0:0::/root:${pkgs.runtimeShell}
    hermes:x:65532:65532::/var/empty:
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
in

pkgs.dockerTools.buildLayeredImage {
  # No User: the gateway binds the privileged webhook port (8644); the
  # hermes user is kept for a future securityContext + NET_BIND_SERVICE.
  config = {
    Entrypoint = [
      "hermes"
      "gateway"
    ];
    Env = [ "HOME=/var/hermes" ];
    ExposedPorts = {
      "8644/tcp" = { };
    };
  };

  contents = [
    pkgs.dockerTools.caCertificates
    pkgs.dockerTools.usrBinEnv
    pkgs.busybox
    hermes-agent
    etcPasswd
    etcGroup
    etcShadow
    etcGshadow
  ];

  fakeRootCommands = ''
    mkdir -p ./var/hermes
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
