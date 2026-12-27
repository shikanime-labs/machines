{ pkgs, lib, ... }:

let
  extproc = pkgs.buildGoModule rec {
    pname = "ai-gateway-extproc";
    version = "1.3.0";
    src = pkgs.fetchFromGitHub {
      owner = "envoyproxy";
      repo = "ai-gateway";
      rev = "v${version}";
      hash = "sha256-2UY7FcU0uEUWG/bohOH4yYRE/hmVTMjtBEwzVMfVYFU=";
    };
    patches = [ ./sort-json-keys.patch ];
    vendorHash = "sha256-liszGX4T46AsOTMxBr/JI+X21y1ufmB+BSsZ598GFVA=";
    env.CGO_ENABLED = 0;
    subPackages = [ "cmd/extproc" ];
    ldflags = [
      "-s"
      "-w"
      "-X github.com/envoyproxy/ai-gateway/internal/version.version=v${version}"
    ];
    meta = with lib; {
      description = "Envoy AI Gateway's external processor, with stable JSON key order";
      homepage = "https://github.com/envoyproxy/ai-gateway";
      license = licenses.asl20;
      mainProgram = "extproc";
    };
  };
in
pkgs.dockerTools.buildLayeredImage {
  config = {
    Entrypoint = [ (lib.getExe extproc) ];
    User = "65532:65532";
  };
  contents = [ pkgs.dockerTools.caCertificates ];
  meta = with lib; {
    description = "Envoy AI Gateway external processor container";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
  name = "ai-gateway-extproc";
  tag = "latest";
}
