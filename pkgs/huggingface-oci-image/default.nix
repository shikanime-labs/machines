{ pkgs, lib, ... }:

let
  etcPasswd = pkgs.writeTextDir "etc/passwd" ''
    root:x:0:0::/root:${pkgs.runtimeShell}
    huggingface:x:65532:65532::/var/empty:
  '';
  etcGroup = pkgs.writeTextDir "etc/group" ''
    root:x:0:
    huggingface:x:65532:
  '';
  etcShadow = pkgs.writeTextDir "etc/shadow" ''
    root:!x:::::::
    huggingface:!:::::::
  '';
  etcGshadow = pkgs.writeTextDir "etc/gshadow" ''
    root:x::
    huggingface:x::
  '';
in

pkgs.dockerTools.buildLayeredImage {
  name = "huggingface";
  tag = "latest";

  contents = [
    pkgs.dockerTools.caCertificates
    pkgs.dockerTools.usrBinEnv
    pkgs.busybox
    pkgs.python3Packages.huggingface-hub
    etcPasswd
    etcGroup
    etcShadow
    etcGshadow
  ];

  fakeRootCommands = ''
    mkdir -p ./var/huggingface
    chown 65532:65532 ./var/huggingface
  '';

  config = {
    Entrypoint = [ "/bin/sh" ];
    Env = [ "HOME=/var/huggingface" ];
    User = "65532:65532";
  };

  meta = with lib; {
    description = "Hugging Face CLI downloader container";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
}
