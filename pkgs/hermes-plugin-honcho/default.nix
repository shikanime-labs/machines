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
    cp -r $src/hermes-plugin-honcho/. $out/
    runHook postInstall
  '';

  meta = {
    description = "Honcho AI-native memory plugin for Hermes Agent";
    license = lib.licenses.mit;
  };

  pname = "hermes-plugin-honcho";
  src = fetchFromGitHub version;
}
