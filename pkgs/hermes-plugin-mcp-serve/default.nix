{
  fetchFromGitHub,
  lib,
  stdenv,
}:

let
  version = lib.importJSON ./version.json;
in
stdenv.mkDerivation {
  inherit (version) version;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    cp -r $src/mcp-serve/. $out/
    runHook postInstall
  '';

  meta = {
    description = "Hermes Agent MCP server plugin";
    license = lib.licenses.mit;
  };

  pname = "hermes-plugin-mcp-serve";
  src = fetchFromGitHub version;
}
