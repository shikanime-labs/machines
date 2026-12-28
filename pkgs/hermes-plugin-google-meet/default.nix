{
  fetchFromGitHub,
  lib,
  stdenvNoCC,
}:

let
  version = lib.importJSON ./version.json;
in
stdenvNoCC.mkDerivation {
  inherit (version) version;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    cp -r google-meet $out
    runHook postInstall
  '';

  meta = {
    description = "Google Meet plugin for Hermes Agent";
    license = lib.licenses.mit;
  };

  pname = "hermes-plugin-google-meet";

  postPatch = ''
    substituteInPlace google-meet/pyproject.toml \
      --replace-fail 'playwright==' 'playwright>='
  '';

  src = fetchFromGitHub version;
}
