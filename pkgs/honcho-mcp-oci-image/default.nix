{ pkgs, lib, ... }:

let
  version = "3.10.0";
  etcPasswd = pkgs.writeTextDir "etc/passwd" ''
    root:x:0:0::/root:${pkgs.runtimeShell}
    honcho-mcp:x:65532:65532::/var/empty:
  '';
  etcGroup = pkgs.writeTextDir "etc/group" ''
    root:x:0:
    honcho-mcp:x:65532:
  '';
  etcShadow = pkgs.writeTextDir "etc/shadow" ''
    root:!x:::::::
    honcho-mcp:!:::::::
  '';
  etcGshadow = pkgs.writeTextDir "etc/gshadow" ''
    root:x::
    honcho-mcp:x::
  '';
  honcho-mcp = pkgs.buildNpmPackage {
    pname = "honcho-mcp";
    inherit version;

    src = pkgs.fetchFromGitHub {
      owner = "plastic-labs";
      repo = "honcho";
      tag = "v${version}";
      hash = "sha256-quG9Ee0BZRzlvWGOrnCOzqiShYLftgAbGEbs49Fx1SQ=";
    };
    sourceRoot = "source/mcp";

    # Upstream ships only `bun.lock`; the npm lock vendored next to this file
    # carries the same pinned versions and integrity hashes, so the dependency
    # set stays deterministic under npm. Upstream's `preinstall` refuses every
    # npm invocation, which the npm-driven fetch and install here cannot
    # accept: the dependencies are fetched by npm and the server runs on bun.
    postPatch = ''
      cp ${./package-lock.json} package-lock.json
      sed -i '/"preinstall":/d' package.json
    '';

    npmDepsHash = "sha256-ZCQruTg8yTVg00oDenz0PYBMw26XIxqH9xpiUAxipyU=";
    npmFlags = [
      "--no-audit"
      "--no-fund"
    ];
    dontNpmBuild = true;
    nativeBuildInputs = [ pkgs.bun ];
    doInstallCheck = true;
    postInstallCheck = ''
      cd "$out/lib/node_modules/honcho-mcp"
      bun -e 'await import("./src/server.ts")'
    '';

    meta = {
      description = "Honcho Model Context Protocol server (Streamable HTTP)";
      homepage = "https://github.com/plastic-labs/honcho/tree/v${version}/mcp";
      license = lib.licenses.agpl3Only;
      platforms = pkgs.bun.meta.platforms;
    };
  };
in
pkgs.dockerTools.buildLayeredImage {
  name = "honcho-mcp";
  tag = "latest";

  config = {
    Cmd = [
      "bun"
      "src/http.ts"
    ];
    Env = [
      "HOST=0.0.0.0"
      "PORT=3000"
    ];
    ExposedPorts = {
      "3000/tcp" = { };
    };
    User = "65532:65532";
    WorkingDir = "${honcho-mcp}/lib/node_modules/honcho-mcp";
  };
  contents = [
    pkgs.dockerTools.caCertificates
    pkgs.dockerTools.usrBinEnv
    pkgs.bun
    pkgs.busybox
    honcho-mcp
    etcGshadow
    etcGroup
    etcPasswd
    etcShadow
  ];
  meta = with lib; {
    description = "Honcho MCP server container";
    license = licenses.agpl3Only;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
}
