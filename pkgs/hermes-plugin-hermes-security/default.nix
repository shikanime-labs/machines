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
  pname = "hermes-plugin-hermes-security";

  src = fetchFromGitHub version;

  installPhase = ''
    runHook preInstall
    cp -r $src/hermes-security/. $out/
    runHook postInstall
  '';

  dontBuild = true;

  meta = {
    description = "Hermes Agent local repository security review plugin";
    license = lib.licenses.asl20;
  };
}
